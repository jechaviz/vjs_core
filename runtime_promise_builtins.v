module vjs_core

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
	resolve         Value
	reject          Value
	all_index       int = -1
	item_index      int = -1
	source_rejected bool
}

struct PromiseSlot {
mut:
	settled       bool
	rejected      bool
	value         Value
	has_thenable  bool
	thenable      Value
	thenable_then Value
	reactions     []PromiseReaction
}

struct PromiseAllSlot {
mut:
	pending  int
	settled  bool
	rejected bool
	values   []Value
	child    int
	resolve  Value
	reject   Value
}

fn is_promise_constructor(name string) bool {
	return name == 'Promise'
}

fn (mut runtime Runtime) new_promise(args []Expr) !Value {
	return runtime.new_promise_values(runtime.eval_argument_values(args)!, runtime.lookup('Promise') or {
		builtin_promise_constructor()
	})!
}

fn (mut runtime Runtime) call_promise_static(name string, args []Expr) !Value {
	return runtime.call_promise_static_values_with_this(name, runtime.eval_argument_values(args)!, runtime.lookup('Promise') or {
		builtin_promise_constructor()
	})
}

fn (mut runtime Runtime) call_promise_static_values(name string, values []Value) !Value {
	return runtime.call_promise_static_values_with_this(name, values, undefined_value())
}

fn (mut runtime Runtime) call_promise_member(name string, base Value, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	return match name {
		'then' { runtime.call_promise_prototype_native_values('then', base, values)! }
		'catch' { runtime.call_promise_prototype_native_values('catch', base, values)! }
		'finally' { runtime.call_promise_prototype_native_values('finally', base, values)! }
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
	runtime.flush_promise_thenable(source)!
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
			runtime.settle_reaction_from_callback_result(reaction, result)!
		} else {
			runtime.reject_promise_reaction(reaction, source.value)!
		}
		return
	}
	if is_callable(reaction.fulfilled) {
		result := runtime.call_promise_callback(reaction.fulfilled, [source.value])!
		runtime.settle_reaction_from_callback_result(reaction, result)!
		return
	}
	runtime.resolve_promise_reaction(reaction, source.value)!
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
	if func.text == restricted_function_thrower_native {
		return runtime.throw_type_error('restricted function property')
	}
	if is_bound_function(func) {
		return runtime.call_bound_function_values(func, args)
	}
	if is_iterator_native_function(func) {
		return runtime.call_iterator_native_function_values(func, args)
	}
	if is_regexp_annex_b_accessor_native(func.text) {
		return runtime.call_regexp_annex_b_accessor(func, undefined_value(), args)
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
	if func.text == generator_function_constructor_native {
		return runtime.generator_function_constructor_value(args)
	}
	if func.text == other_realm_generator_function_constructor_native {
		return runtime.other_realm_generator_function_constructor_value(func, args)
	}
	if func.text == async_function_constructor_native {
		return runtime.async_function_constructor_value(args)
	}
	if func.text == other_realm_async_function_constructor_native {
		return runtime.other_realm_async_function_constructor_value(func, args)
	}
	if func.text == async_generator_function_constructor_native {
		return runtime.async_generator_function_constructor_value(args)
	}
	if func.text == other_realm_async_generator_function_constructor_native {
		return runtime.other_realm_async_generator_function_constructor_value(func, args)
	}
	if func.text == 'Global.Array' {
		return runtime.array_constructor_values(args)
	}
	if func.text == 'Global.RegExp' {
		return runtime.regexp_call_runtime_values(args)
	}
	if is_proxy_revoke_native(func.text) {
		return runtime.proxy_revoke_native(func.text)
	}
	if func.text == 'OtherRealm.Function' {
		return runtime.other_realm_function_value(func, args)
	}
	if func.text == 'OtherRealm.eval' {
		if args.len == 0 || args[0].kind != .str {
			return if args.len == 0 { undefined_value() } else { args[0] }
		}
		return runtime.other_realm_eval_source_text(args[0].text, undefined_value())
	}
	if func.text == 'Global.eval' {
		if args.len == 0 || args[0].kind != .str {
			return if args.len == 0 { undefined_value() } else { args[0] }
		}
		return runtime.eval_direct_source_text(args[0].text)
	}
	if func.text == 'Global.fetch' {
		return runtime.call_host_fetch_values(args)
	}
	if func.text == 'Global.Iterator' {
		return runtime.throw_type_error('Iterator constructor requires a distinct newTarget')
	}
	if func.text.starts_with('Global.') && is_error_constructor(func.text.all_after('Global.')) {
		return runtime.error_object_value_from_constructor_values(func, args)!
	}
	if is_temporal_global_getter_native(func.text) {
		return temporal_global_property_value(func.text)
	}
	if is_temporal_native_constructor(func.text) {
		return runtime.throw_type_error('Temporal.${temporal_constructor_name(func.text)} constructor requires new')
	}
	if func.text == 'Global.DisposableStack' || func.text == 'Global.AsyncDisposableStack' {
		return runtime.throw_type_error('${func.text.all_after('Global.')} constructor requires new')
	}
	if collection_constructor_is_lazy(func) {
		return runtime.throw_type_error('${func.text.all_after('Global.')} constructor requires new')
	}
	if is_weak_ref_native_constructor(func.text) {
		return runtime.throw_type_error('${func.text.all_after('.')} constructor requires new')
	}
	if func.text == 'Test262.IsHTMLDDA' {
		return null_value()
	}
	if is_test262_agent_native(func.text) {
		return runtime.call_test262_agent_native(func.text, args)
	}
	if func.text == promise_capability_executor_native {
		return runtime.call_promise_capability_executor(func, args)
	}
	if is_promise_finally_callback_native(func.text) {
		return runtime.call_promise_finally_callback(func, args)
	}
	if is_promise_combinator_element_native(func.text) {
		return runtime.call_promise_combinator_element(func, args)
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
		return runtime.eval_test262_script_source_text(args[0].text)
	}
	if is_test262_assert_native(func.text) {
		return runtime.call_test262_assert_native(func.text, args)
	}
	if func.text == test262_passthrough_factory_native {
		return call_test262_passthrough_factory(args)
	}
	if func.text == test262_immutable_factory_native
		|| func.text.starts_with('${test262_immutable_factory_native}.') {
		return runtime.call_test262_immutable_factory(func, args)!
	}
	if func.text == 'Test262.createRealm' {
		return runtime.test262_create_realm_object()
	}
	if func.text == 'Global.import' {
		return runtime.dynamic_import_promise(args)
	}
	if func.text == 'Global.import.source' {
		return runtime.dynamic_import_source_promise(args)
	}
	if func.text == 'Global.import.defer' {
		return runtime.dynamic_import_defer_promise(args)
	}
	if func.text == 'OtherRealm.RegExp' {
		return runtime.other_realm_regexp_value(args)!
	}
	if func.text == 'Velo.RegExpSubclass' {
		return runtime.regexp_subclass_value(args)!
	}
	if is_typed_array_native(func.text) {
		return runtime.throw_type_error('${func.text.all_after('Global.')} constructor requires new')
	}
	if is_array_buffer_native(func.text) {
		return runtime.throw_type_error('${array_buffer_native_constructor_name(func.text)} constructor requires new')
	}
	if is_proxy_native(func.text) {
		return runtime.throw_type_error('Proxy constructor requires new')
	}
	if is_web_platform_constructor_native(func.text) {
		return runtime.throw_type_error("Constructor ${func.text.all_after('Global.')} requires 'new'")
	}
	if is_static_native_function(func.text) {
		return runtime.call_static_native_function_values(func, args)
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
	if runtime.queue_promise_thenable(slot, value)! {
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
	if is_callable(callback) {
		return runtime.call_callable_value_preserving_this_update(callback, args, undefined_value())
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

fn (mut runtime Runtime) settle_reaction_from_callback_result(reaction PromiseReaction, value Value) ! {
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.reject_promise_reaction(reaction, thrown)!
		return
	}
	runtime.resolve_promise_reaction(reaction, value)!
}

fn (mut runtime Runtime) resolve_promise_reaction(reaction PromiseReaction, value Value) ! {
	if is_callable(reaction.resolve) {
		runtime.call_callable_value_preserving_this_update(reaction.resolve, [value],
			undefined_value())!
		return
	}
	runtime.resolve_promise(reaction.child, value)!
}

fn (mut runtime Runtime) reject_promise_reaction(reaction PromiseReaction, value Value) ! {
	if is_callable(reaction.reject) {
		runtime.call_callable_value_preserving_this_update(reaction.reject, [value],
			undefined_value())!
		return
	}
	runtime.settle_promise(reaction.child, value, true)!
}

fn (mut runtime Runtime) promise_all(source Value, constructor Value) !Value {
	return runtime.promise_all_stream(source, constructor)!
}

fn (mut runtime Runtime) promise_all_wait(all_index int, item_index int, source int) ! {
	runtime.promise_all_wait_kind(all_index, item_index, source, .all_item)!
}

fn (mut runtime Runtime) run_all_item_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	if source.rejected {
		runtime.promise_all_reject(reaction.all_index, source.value)!
		return
	}
	runtime.promise_all_resolve_element(reaction.all_index, reaction.item_index, source.value)!
}

fn (mut runtime Runtime) promise_all_fulfill(all_index int, value Value) ! {
	mut all := runtime.promise_all_slots[all_index]
	if all.settled {
		return
	}
	all.settled = true
	runtime.promise_all_slots[all_index] = all
	runtime.resolve_promise_capability(all.resolve, all.child, value)!
	if runtime.throwing {
		runtime.reject_promise_capability_from_current(all.reject, all.child)!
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
	if all.settled {
		return
	}
	all.settled = true
	all.rejected = true
	child := all.child
	reject := all.reject
	runtime.promise_all_slots[all_index] = all
	runtime.reject_promise_capability(reject, child, value)!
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
