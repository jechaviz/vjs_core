module veloscript_core

const promise_resolve_native = '__promise_resolve__'
const promise_reject_native = '__promise_reject__'

enum PromiseReactionKind {
	then_reaction
	catch_reaction
	finally_reaction
	finally_wait
	forward
	all_item
	all_settled_item
	race_item
	any_item
}

struct PromiseReaction {
	kind            PromiseReactionKind
	fulfilled       Value
	rejected        Value
	finalizer       Value
	child           int
	all_index       int = -1
	item_index      int = -1
	source_rejected bool
}

struct PromiseSlot {
mut:
	settled   bool
	rejected  bool
	value     Value
	reactions []PromiseReaction
}

struct PromiseAllSlot {
mut:
	pending  int
	rejected bool
	values   []Value
	child    int
}

fn is_promise_constructor(name string) bool {
	return name == 'Promise'
}

fn (mut runtime Runtime) new_promise(args []Expr) !Value {
	if args.len == 0 {
		return error('Promise resolver is not a function')
	}
	executor := runtime.eval_expr(args[0])!
	if executor.kind != .func {
		return error('Promise resolver is not a function')
	}
	slot := runtime.add_pending_promise_slot()
	runtime.call_user_function_values(executor, [
		native_function_value(promise_resolve_native, slot),
		native_function_value(promise_reject_native, slot),
	], undefined_value(), false)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(slot, thrown, true)!
	}
	return promise_value(slot)
}

fn (mut runtime Runtime) call_promise_static(name string, args []Expr) !Value {
	return runtime.call_promise_static_values(name, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) call_promise_static_values(name string, values []Value) !Value {
	match name {
		'resolve' {
			value := if values.len > 0 { values[0] } else { undefined_value() }
			return runtime.promise_resolve_value(value)!
		}
		'reject' {
			value := if values.len > 0 { values[0] } else { undefined_value() }
			return runtime.settled_promise(value, true)
		}
		'all' {
			source := if values.len > 0 { values[0] } else { array_value([]) }
			return runtime.promise_all(source)!
		}
		'allSettled' {
			source := if values.len > 0 { values[0] } else { array_value([]) }
			return runtime.promise_all_settled(source)!
		}
		'any' {
			source := if values.len > 0 { values[0] } else { array_value([]) }
			return runtime.promise_any(source)!
		}
		'race' {
			source := if values.len > 0 { values[0] } else { array_value([]) }
			return runtime.promise_race(source)!
		}
		'try' {
			return runtime.promise_try(values)!
		}
		'withResolvers' {
			return runtime.promise_with_resolvers()
		}
		else {
			return error('unsupported Promise.${name}')
		}
	}
}

fn (mut runtime Runtime) promise_try(values []Value) !Value {
	slot := runtime.add_pending_promise_slot()
	if values.len == 0 || !is_callable(values[0]) {
		message := string_value('Promise.try callback must be a function')
		runtime.settle_promise(slot, error_object_value('TypeError', message), true)!
		return promise_value(slot)
	}
	result := runtime.call_callable_value(values[0], values[1..], undefined_value())!
	runtime.settle_child_from_callback_result(slot, result)!
	return promise_value(slot)
}

fn (mut runtime Runtime) call_promise_member(name string, base Value, args []Expr) !Value {
	slot := runtime.promise_slot_index(base)!
	return match name {
		'then' { runtime.promise_then(slot, args)! }
		'catch' { runtime.promise_catch(slot, args)! }
		'finally' { runtime.promise_finally(slot, args)! }
		else { error('unsupported Promise.prototype.${name}') }
	}
}

fn (mut runtime Runtime) promise_then(source int, args []Expr) !Value {
	child := runtime.add_pending_promise_slot()
	reaction := PromiseReaction{
		kind:      .then_reaction
		fulfilled: if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
		rejected:  if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
		child:     child
	}
	runtime.react_or_queue(source, reaction)!
	return promise_value(child)
}

fn (mut runtime Runtime) promise_catch(source int, args []Expr) !Value {
	child := runtime.add_pending_promise_slot()
	reaction := PromiseReaction{
		kind:      .catch_reaction
		fulfilled: if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
		child:     child
	}
	runtime.react_or_queue(source, reaction)!
	return promise_value(child)
}

fn (mut runtime Runtime) promise_finally(source int, args []Expr) !Value {
	child := runtime.add_pending_promise_slot()
	reaction := PromiseReaction{
		kind:      .finally_reaction
		finalizer: if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
		child:     child
	}
	runtime.react_or_queue(source, reaction)!
	return promise_value(child)
}

fn (mut runtime Runtime) react_or_queue(source int, reaction PromiseReaction) ! {
	slot := runtime.promise_slots[source]
	if slot.settled {
		runtime.run_promise_reaction(reaction, slot)!
		return
	}
	runtime.queue_promise_reaction(source, reaction)!
}

fn (mut runtime Runtime) run_promise_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	match reaction.kind {
		.then_reaction { runtime.run_then_reaction(reaction, source)! }
		.catch_reaction { runtime.run_catch_reaction(reaction, source)! }
		.finally_reaction { runtime.run_finally_reaction(reaction, source)! }
		.finally_wait { runtime.run_finally_wait(reaction, source)! }
		.forward { runtime.settle_promise(reaction.child, source.value, source.rejected)! }
		.all_item { runtime.run_all_item_reaction(reaction, source)! }
		.all_settled_item { runtime.run_all_settled_item_reaction(reaction, source)! }
		.race_item { runtime.run_race_item_reaction(reaction, source)! }
		.any_item { runtime.run_any_item_reaction(reaction, source)! }
	}
}

fn (mut runtime Runtime) run_then_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	if source.rejected {
		if is_callable(reaction.rejected) {
			result := runtime.call_promise_callback(reaction.rejected, [source.value])!
			runtime.settle_child_from_callback_result(reaction.child, result)!
		} else {
			runtime.settle_promise(reaction.child, source.value, true)!
		}
		return
	}
	if is_callable(reaction.fulfilled) {
		result := runtime.call_promise_callback(reaction.fulfilled, [source.value])!
		runtime.settle_child_from_callback_result(reaction.child, result)!
		return
	}
	runtime.settle_promise(reaction.child, source.value, false)!
}

fn (mut runtime Runtime) run_catch_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	if source.rejected && is_callable(reaction.fulfilled) {
		result := runtime.call_promise_callback(reaction.fulfilled, [source.value])!
		runtime.settle_child_from_callback_result(reaction.child, result)!
		return
	}
	runtime.settle_promise(reaction.child, source.value, source.rejected)!
}

fn (mut runtime Runtime) run_finally_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	if is_callable(reaction.finalizer) {
		result := runtime.call_promise_callback(reaction.finalizer, [])!
		if runtime.throwing {
			runtime.settle_child_from_callback_result(reaction.child, result)!
			return
		}
		if result.kind == .promise {
			final_slot := runtime.promise_slot(result)!
			if final_slot.rejected {
				runtime.settle_promise(reaction.child, final_slot.value, true)!
				return
			}
			if !final_slot.settled {
				final_index := runtime.promise_slot_index(result)!
				runtime.queue_promise_reaction(final_index, PromiseReaction{
					kind:            .finally_wait
					fulfilled:       source.value
					child:           reaction.child
					source_rejected: source.rejected
				})!
				return
			}
		}
	}
	runtime.settle_promise(reaction.child, source.value, source.rejected)!
}

fn (mut runtime Runtime) run_finally_wait(reaction PromiseReaction, source PromiseSlot) ! {
	if source.rejected {
		runtime.settle_promise(reaction.child, source.value, true)!
		return
	}
	runtime.settle_promise(reaction.child, reaction.fulfilled, reaction.source_rejected)!
}

fn (mut runtime Runtime) call_native_function(func Value, args []Expr) !Value {
	if func.text.starts_with('Atomics.') {
		return runtime.call_atomics_static(func.text.all_after('Atomics.'), args)
	}
	return runtime.call_native_function_values_with_this(func, runtime.eval_argument_values(args)!,
		undefined_value())
}

fn (mut runtime Runtime) call_native_function_values(func Value, args []Value) !Value {
	if is_bound_function(func) {
		return runtime.call_bound_function_values(func, args)
	}
	if is_iterator_native_function(func) {
		return runtime.call_iterator_native_function_values(func, args)
	}
	if is_regexp_legacy_accessor_native(func.text) {
		return runtime.call_regexp_legacy_accessor(func, undefined_value(), args)
	}
	if is_generator_native_function(func) {
		return runtime.call_generator_native_function_values(func, args)
	}
	if func.text == 'Global.Symbol' {
		return runtime.symbol_constructor_values(args)
	}
	if func.text == 'Global.Function' {
		return runtime.function_constructor_value(args)
	}
	if func.text == 'Global.Array' {
		return runtime.array_constructor_values(args)
	}
	if is_proxy_revoke_native(func.text) {
		return runtime.proxy_revoke_native(func.text)
	}
	if func.text == 'OtherRealm.Function' {
		return runtime.other_realm_function_value(args)
	}
	if func.text == 'Global.eval' {
		if args.len == 0 || args[0].kind != .str {
			return if args.len == 0 { undefined_value() } else { args[0] }
		}
		return runtime.eval_direct_source_text(args[0].text)
	}
	if func.text == 'Test262.IsHTMLDDA' {
		return null_value()
	}
	if is_abstract_module_source_native(func.text) {
		return runtime.call_abstract_module_source_native(func.text, undefined_value())
	}
	if func.text == 'Test262.detachArrayBuffer' {
		if args.len > 0 && is_array_buffer_value(args[0]) {
			runtime.detach_array_buffer_value(args[0])
		} else {
			runtime.array_buffer_detach_epoch++
		}
		return undefined_value()
	}
	if func.text == 'Test262.evalScript' {
		if args.len == 0 || args[0].kind != .str {
			return undefined_value()
		}
		return runtime.eval_script_source_text(args[0].text)
	}
	if is_test262_assert_native(func.text) {
		return runtime.call_test262_assert_native(func.text, args)
	}
	if func.text == test262_passthrough_factory_native {
		return call_test262_passthrough_factory(args)
	}
	if func.text == 'Test262.createRealm' {
		return object_value({
			'global': object_value({
				'AggregateError':  other_realm_aggregate_error_constructor()
				'Array':           other_realm_array_constructor()
				'ArrayBuffer':     other_realm_array_buffer_constructor()
				'Function':        other_realm_function_constructor()
				'Object':          other_realm_object_constructor()
				'RegExp':          other_realm_regexp_constructor()
				'String':          other_realm_string_constructor()
				'SuppressedError': other_realm_suppressed_error_constructor()
				'TypeError':       global_native_function('TypeError')
			})
		})
	}
	if func.text == 'Global.import' {
		source := if args.len > 0 { args[0].display() } else { '' }
		namespace := runtime.module_namespace(source) or {
			return runtime.settled_promise(string_value(err.msg()), true)
		}
		return runtime.settled_promise(namespace, false)
	}
	if func.text == 'OtherRealm.RegExp' {
		return other_realm_regexp_value(args)!
	}
	if func.text == 'Velo.RegExpSubclass' {
		return regexp_subclass_value(args)!
	}
	if is_typed_array_native(func.text) {
		return runtime.typed_array_constructor_values(func.text.all_after('Global.'), args)
	}
	if is_array_buffer_native(func.text) {
		return runtime.throw_type_error('${array_buffer_native_constructor_name(func.text)} constructor requires new')
	}
	if is_proxy_native(func.text) {
		return proxy_constructor_values(args)
	}
	if is_static_native_function(func.text) {
		return runtime.call_static_native_function_values(func.text, args)
	}
	value := if args.len > 0 { args[0] } else { undefined_value() }
	slot := int(func.number)
	match func.text {
		promise_resolve_native {
			runtime.resolve_promise(slot, value)!
			return undefined_value()
		}
		promise_reject_native {
			runtime.settle_promise(slot, value, true)!
			return undefined_value()
		}
		else {
			return error('unsupported native function ${func.text}')
		}
	}
}

fn (mut runtime Runtime) resolve_promise(slot int, value Value) ! {
	if value.kind == .promise {
		runtime.adopt_promise(slot, value)!
		return
	}
	if runtime.assimilate_thenable(slot, value)! {
		return
	}
	runtime.settle_promise(slot, value, false)!
}

fn (mut runtime Runtime) promise_resolve_value(value Value) !Value {
	if value.kind == .promise {
		return value
	}
	slot := runtime.add_pending_promise_slot()
	runtime.resolve_promise(slot, value)!
	return promise_value(slot)
}

fn (mut runtime Runtime) assimilate_thenable(slot int, value Value) !bool {
	then := reflect_get(value, 'then')
	if !is_callable(then) {
		return false
	}
	runtime.call_callable_value(then, [
		native_function_value(promise_resolve_native, slot),
		native_function_value(promise_reject_native, slot),
	], value)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(slot, thrown, true)!
	}
	return true
}

fn (mut runtime Runtime) adopt_promise(target int, source Value) ! {
	source_index := runtime.promise_slot_index(source)!
	if target == source_index {
		message := string_value('Chaining cycle detected for promise')
		runtime.settle_promise(target, error_object_value('TypeError', message), true)!
		return
	}
	slot := runtime.promise_slots[source_index]
	if slot.settled {
		runtime.settle_promise(target, slot.value, slot.rejected)!
		return
	}
	runtime.queue_promise_reaction(source_index, PromiseReaction{
		kind:  .forward
		child: target
	})!
}

fn (mut runtime Runtime) call_promise_callback(callback Value, args []Value) !Value {
	if callback.kind == .func {
		return runtime.call_user_function_values(callback, args, undefined_value(), false)
	}
	if callback.kind == .native_func {
		return runtime.call_native_function_values(callback, args)
	}
	return error('promise callback is not a function')
}

fn (mut runtime Runtime) settle_child_from_callback_result(child int, value Value) ! {
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(child, thrown, true)!
		return
	}
	runtime.resolve_promise(child, value)!
}

fn (mut runtime Runtime) promise_all(source Value) !Value {
	items := iterable_items(source)!
	child := runtime.add_pending_promise_slot()
	mut values := []Value{cap: items.len}
	for _ in 0 .. items.len {
		values << undefined_value()
	}
	all_index := runtime.promise_all_slots.len
	runtime.promise_all_slots << PromiseAllSlot{
		values: values
		child:  child
	}
	for index, item in items {
		promise_item := runtime.promise_resolve_value(item)!
		slot := runtime.promise_slot(promise_item)!
		if slot.settled {
			if slot.rejected {
				runtime.promise_all_reject(all_index, slot.value)!
				return promise_value(child)
			}
			runtime.promise_all_set_value(all_index, index, slot.value)!
			continue
		}
		source_index := runtime.promise_slot_index(promise_item)!
		runtime.promise_all_wait(all_index, index, source_index)!
	}
	all := runtime.promise_all_slots[all_index]
	if all.pending == 0 && !all.rejected {
		runtime.settle_promise(child, array_value(all.values), false)!
	}
	return promise_value(child)
}

fn (mut runtime Runtime) promise_all_wait(all_index int, item_index int, source int) ! {
	runtime.promise_all_wait_kind(all_index, item_index, source, .all_item)!
}

fn (mut runtime Runtime) run_all_item_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	if source.rejected {
		runtime.promise_all_reject(reaction.all_index, source.value)!
		return
	}
	mut all := runtime.promise_all_slots[reaction.all_index]
	if all.rejected {
		return
	}
	all.values[reaction.item_index] = source.value
	all.pending--
	done := all.pending == 0
	values := all.values.clone()
	child := all.child
	runtime.promise_all_slots[reaction.all_index] = all
	if done {
		runtime.settle_promise(child, array_value(values), false)!
	}
}

fn (mut runtime Runtime) promise_all_set_value(all_index int, item_index int, value Value) ! {
	mut all := runtime.promise_all_slots[all_index]
	if item_index < 0 || item_index >= all.values.len {
		return error('invalid Promise.all index')
	}
	all.values[item_index] = value
	runtime.promise_all_slots[all_index] = all
}

fn (mut runtime Runtime) promise_all_reject(all_index int, value Value) ! {
	mut all := runtime.promise_all_slots[all_index]
	if all.rejected {
		return
	}
	all.rejected = true
	child := all.child
	runtime.promise_all_slots[all_index] = all
	runtime.settle_promise(child, value, true)!
}

fn (mut runtime Runtime) settled_promise(value Value, rejected bool) Value {
	slot := runtime.add_pending_promise_slot()
	runtime.promise_slots[slot] = PromiseSlot{
		settled:  true
		rejected: rejected
		value:    value
	}
	return promise_value(slot)
}

fn (mut runtime Runtime) pending_promise() Value {
	return promise_value(runtime.add_pending_promise_slot())
}

fn (mut runtime Runtime) add_pending_promise_slot() int {
	slot := runtime.promise_slots.len
	runtime.promise_slots << PromiseSlot{
		value: undefined_value()
	}
	return slot
}

fn (mut runtime Runtime) settle_promise(slot int, value Value, rejected bool) ! {
	if slot < 0 || slot >= runtime.promise_slots.len {
		return error('invalid promise slot')
	}
	mut current := runtime.promise_slots[slot]
	if current.settled {
		return
	}
	reactions := current.reactions.clone()
	current.settled = true
	current.rejected = rejected
	current.value = value
	current.reactions = []PromiseReaction{}
	runtime.promise_slots[slot] = current
	for reaction in reactions {
		runtime.run_promise_reaction(reaction, runtime.promise_slots[slot])!
	}
}

fn (mut runtime Runtime) queue_promise_reaction(slot int, reaction PromiseReaction) ! {
	if slot < 0 || slot >= runtime.promise_slots.len {
		return error('invalid promise slot')
	}
	mut current := runtime.promise_slots[slot]
	current.reactions << reaction
	runtime.promise_slots[slot] = current
}

fn (runtime Runtime) promise_slot(value Value) !PromiseSlot {
	slot := runtime.promise_slot_index(value)!
	return runtime.promise_slots[slot]
}

fn (runtime Runtime) promise_slot_index(value Value) !int {
	slot := int(value.number)
	if slot < 0 || slot >= runtime.promise_slots.len {
		return error('invalid promise slot')
	}
	return slot
}

fn is_callable(value Value) bool {
	return value.kind == .func || value.kind == .native_func
}
