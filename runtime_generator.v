module veloscript_core

const generator_function_flag = 'generator'
const async_generator_function_flag = 'async_generator'
const generator_next_native = '__veloscript_generator_next__'
const generator_return_native = '__veloscript_generator_return__'
const generator_throw_native = '__veloscript_generator_throw__'
const generator_iterator_native = '__veloscript_generator_iterator__'
const async_generator_function_constructor_native = 'Global.AsyncGeneratorFunction'
const other_realm_async_generator_function_constructor_native = 'OtherRealm.AsyncGeneratorFunction'
const async_generator_next_native = '__veloscript_async_generator_next__'
const async_generator_return_native = '__veloscript_async_generator_return__'
const async_generator_throw_native = '__veloscript_async_generator_throw__'
const async_generator_iterator_native = '__veloscript_async_generator_iterator__'
const async_generator_slot_key = '__veloscript_async_generator_slot__'
const realm_global_binding_key = '__veloscript_realm_global__'

struct GeneratorSlot {
mut:
	body                     []Stmt
	index                    int
	started                  bool
	delegate                 []Value
	delegate_at              int
	delegate_iterator        Value
	delegate_active          bool
	async_executing          bool
	async_queue              []AsyncGeneratorRequest
	async_queue_head         int
	param_scope              Scope
	body_scope               Scope
	closure                  map[string]Value
	strict_mode              bool
	done                     bool
	executing                bool
	pending_return_yield     bool
	pending_yield_stmt       bool
	pending_yield_stmt_value Stmt
	has_resume_value         bool
	resume_value             Value
	frame_active             bool
	frames                   []GeneratorFrame
	abrupt_return            bool
	abrupt_return_value      Value
	loop_active              bool
	loop_stmt_index          int
	loop_body_index          int
}

struct GeneratorControl {
	returning    bool
	breaking     bool
	continuing   bool
	throwing     bool
	return_value Value
	throw_value  Value
	loop_depth   int
	strict_mode  bool
}

fn is_generator_function(func Value) bool {
	return func.kind == .func && func.flags == generator_function_flag
}

fn is_async_generator_function(func Value) bool {
	return func.kind == .func && func.flags == async_generator_function_flag
}

fn is_generator_native_function(func Value) bool {
	return func.kind == .native_func && (func.text == generator_next_native
		|| func.text == generator_return_native
		|| func.text == generator_throw_native
		|| func.text == generator_iterator_native
		|| func.text == async_generator_next_native
		|| func.text == async_generator_return_native
		|| func.text == async_generator_throw_native
		|| func.text == async_generator_iterator_native)
}

fn (mut runtime Runtime) call_generator_function_values(func Value, arg_values []Value, this_value Value) !Value {
	param_scope, body_scope := runtime.generator_scopes(func, arg_values, this_value)!
	slot := runtime.generator_slots.len
	runtime.generator_slots << GeneratorSlot{
		body:        func.body.clone()
		param_scope: param_scope
		body_scope:  body_scope
		closure:     func.closure.clone()
		strict_mode: runtime.strict_mode || has_strict_directive(func.body)
	}
	return generator_object_with_prototype(slot, object_property_lookup(func, 'prototype'))
}

fn (mut runtime Runtime) call_async_generator_function_values(func Value, arg_values []Value, this_value Value) !Value {
	param_scope, body_scope := runtime.generator_scopes(func, arg_values, this_value)!
	slot := runtime.generator_slots.len
	runtime.generator_slots << GeneratorSlot{
		body:        func.body.clone()
		param_scope: param_scope
		body_scope:  body_scope
		closure:     func.closure.clone()
		strict_mode: runtime.strict_mode || has_strict_directive(func.body)
	}
	return async_generator_object_with_prototype(slot, object_property_lookup(func, 'prototype'))
}

fn generator_object(slot int) Value {
	return generator_object_with_prototype(slot,
		generator_function_instance_prototype_for_realm(default_realm_name))
}

fn (mut runtime Runtime) generator_scopes(func Value, arg_values []Value, this_value Value) !(Scope, Scope) {
	has_closure := func.closure.len > 0
	if has_closure {
		runtime.scopes << Scope{
			values:     func.closure.clone()
			is_closure: true
		}
	}
	runtime.scopes << Scope{
		values: runtime.function_call_bindings(func, arg_values, this_value)
	}
	runtime.apply_default_params(func, arg_values.len) or {
		runtime.scopes.delete(runtime.scopes.len - 1)
		if has_closure {
			runtime.scopes.delete(runtime.scopes.len - 1)
		}
		return err
	}
	runtime.scopes << Scope{
		is_block: true
	}
	runtime.hoist_functions(func.body)
	param_scope := clone_scope(runtime.scopes[runtime.scopes.len - 2])
	body_scope := clone_scope(runtime.scopes[runtime.scopes.len - 1])
	runtime.scopes.delete(runtime.scopes.len - 1)
	runtime.scopes.delete(runtime.scopes.len - 1)
	if has_closure {
		runtime.scopes.delete(runtime.scopes.len - 1)
	}
	return param_scope, body_scope
}

fn clone_scope(scope Scope) Scope {
	return Scope{
		values:     scope.values.clone()
		consts:     scope.consts.clone()
		is_block:   scope.is_block
		is_closure: scope.is_closure
	}
}

fn (mut runtime Runtime) call_generator_native_function_values(func Value, args []Value) !Value {
	if func.text in [async_generator_next_native, async_generator_return_native,
		async_generator_throw_native] {
		return runtime.call_async_generator_native_slot(func.text, int(func.number), args)
	}
	if func.text == async_generator_iterator_native {
		return async_generator_object(int(func.number))
	}
	return runtime.call_generator_native_slot(func.text, int(func.number), args)
}

fn (mut runtime Runtime) resume_generator_slot(mut slot GeneratorSlot, args []Value) !Value {
	if slot.done {
		return iterator_result(undefined_value(), true)
	}
	prepare_generator_next(mut slot, args)
	saved := runtime.save_generator_control()
	has_closure := slot.closure.len > 0
	runtime.enter_generator_control(slot.strict_mode)
	if has_closure {
		runtime.scopes << Scope{
			values:     slot.closure.clone()
			is_closure: true
		}
	}
	runtime.scopes << clone_scope(slot.param_scope)
	runtime.scopes << clone_scope(slot.body_scope)
	result := runtime.run_generator_body(mut slot, has_closure, saved) or {
		runtime.leave_generator_scopes(has_closure)
		runtime.restore_generator_control(saved, false)
		return err
	}
	return result
}

fn (mut runtime Runtime) run_generator_body(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl) !Value {
	for {
		if slot.frame_active {
			result := runtime.resume_generator_frames(mut slot, has_closure, saved)!
			if result.has_value {
				return result.value
			}
			continue
		}
		if slot.pending_yield_stmt {
			runtime.complete_generator_pending_yield_stmt(mut slot)!
			if completion := runtime.generator_completion_value(mut slot, has_closure, saved) {
				return completion
			}
			continue
		}
		if slot.pending_return_yield {
			return runtime.complete_generator_return_yield(mut slot, has_closure, saved)
		}
		if slot.delegate_active {
			value := runtime.generator_delegate_next(mut slot)!
			if slot.delegate_active {
				return runtime.yield_generator_value(mut slot, has_closure, saved, value)
			}
			continue
		}
		if slot.delegate_at < slot.delegate.len {
			value := slot.delegate[slot.delegate_at]
			slot.delegate_at++
			return runtime.yield_generator_value(mut slot, has_closure, saved, value)
		}
		if slot.delegate.len > 0 {
			slot.delegate = []Value{}
			slot.delegate_at = 0
		}
		if slot.loop_active {
			result := runtime.resume_generator_while_loop(mut slot, has_closure, saved)!
			if result.has_value {
				return result.value
			}
			continue
		}
		if slot.index == 0 && generator_has_nested_yield(slot.body) {
			if !generator_body_has_suspendable_while(slot.body)
				&& !generator_body_has_suspendable_try(slot.body) {
				slot.delegate = runtime.collect_generator_yields(slot.body)!
				slot.delegate_at = 0
				slot.index = slot.body.len
				continue
			}
		}
		if slot.index >= slot.body.len {
			break
		}
		runtime.tick()!
		stmt := slot.body[slot.index]
		if generator_stmt_is_suspendable_try(stmt) {
			slot.index++
			start_generator_try_frame(mut slot, stmt)
			result := runtime.resume_generator_frames(mut slot, has_closure, saved)!
			if result.has_value {
				return result.value
			}
			continue
		}
		if generator_stmt_is_suspendable_while(stmt) {
			slot.loop_active = true
			slot.loop_stmt_index = slot.index
			slot.loop_body_index = 0
			result := runtime.resume_generator_while_loop(mut slot, has_closure, saved)!
			if result.has_value {
				return result.value
			}
			continue
		}
		slot.index++
		if stmt.kind == .return_stmt && stmt.value.kind == .yield_expr {
			return runtime.yield_generator_return_expr(mut slot, has_closure, saved, stmt.value)!
		}
		if generator_stmt_has_suspendable_yield_expr(stmt) {
			return runtime.yield_generator_expr_stmt(mut slot, has_closure, saved, stmt)!
		}
		if stmt.kind == .yield_stmt {
			if stmt.mode == 'delegate' {
				runtime.start_generator_delegate(mut slot, runtime.eval_expr(stmt.value)!)!
				slot.delegate_at = 0
				continue
			}
			value := if stmt.value.kind == .empty {
				undefined_value()
			} else {
				runtime.eval_expr(stmt.value)!
			}
			return runtime.yield_generator_value(mut slot, has_closure, saved, value)
		}
		runtime.eval_stmt(stmt)!
		if completion := runtime.generator_completion_value(mut slot, has_closure, saved) {
			return completion
		}
	}
	slot.done = true
	runtime.persist_generator_scopes(mut slot)
	runtime.leave_generator_scopes(has_closure)
	runtime.restore_generator_control(saved, false)
	return iterator_result(undefined_value(), true)
}

fn (mut runtime Runtime) start_generator_delegate(mut slot GeneratorSlot, source Value) ! {
	if source.kind in [.array, .str, .set, .map] {
		slot.delegate = runtime.iterable_items_value(source)!
		return
	}
	if source.kind == .object || source.kind == .func || source.kind == .native_func {
		iterator_method := object_property_lookup(source, property_key(symbol_iterator_value()))
		if is_callable(iterator_method) {
			iterator := runtime.call_callable_value_preserving_this_update(iterator_method, [],
				source)!
			if runtime.throwing {
				return
			}
			if iterator.kind != .object {
				runtime.throw_type_error('iterator is not an object')
				return
			}
			slot.delegate_iterator = iterator
			slot.delegate_active = true
			return
		}
	}
	slot.delegate = runtime.iterable_items_value(source)!
}

fn (mut runtime Runtime) generator_delegate_next(mut slot GeneratorSlot) !Value {
	next := object_property_lookup(slot.delegate_iterator, 'next')
	if !is_callable(next) {
		runtime.throw_type_error('iterator next method is not callable')
		slot.delegate_active = false
		return undefined_value()
	}
	result, updated_iterator := runtime.call_callable_value_with_this_result(next, [],
		slot.delegate_iterator)!
	slot.delegate_iterator = updated_iterator
	runtime.sync_last_call_function_closure_to_live_bindings()
	if runtime.last_call_function_updated {
		slot.delegate_iterator = runtime.generator_iterator_with_updated_next(slot.delegate_iterator,
			runtime.last_call_function_value)
	}
	if runtime.throwing {
		slot.delegate_active = false
		return undefined_value()
	}
	if result.kind != .object {
		runtime.throw_type_error('iterator next result is not an object')
		slot.delegate_active = false
		return undefined_value()
	}
	if object_property_lookup(result, 'done').truthy() {
		slot.delegate_active = false
		slot.delegate_iterator = undefined_value()
		return undefined_value()
	}
	return object_property_lookup(result, 'value')
}

fn (mut runtime Runtime) generator_iterator_with_updated_next(iterator Value, next Value) Value {
	mut fields := iterator.fields.clone()
	mut hidden := iterator.hidden.clone()
	if _ := hidden['next'] {
		hidden['next'] = next
	} else {
		fields['next'] = next
	}
	updated := value_with_own_properties(iterator, fields, hidden)
	return runtime.object_value_preserve_identity(iterator, updated)
}

fn (mut runtime Runtime) return_generator_slot(mut slot GeneratorSlot, args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if slot.done {
		return iterator_result(value, true)
	}
	if slot.delegate_active {
		return_method := object_property_lookup(slot.delegate_iterator, 'return')
		if return_method.kind != .undefined {
			if !is_callable(return_method) {
				slot.done = true
				slot.delegate_active = false
				return runtime.throw_type_error('iterator return method is not callable')
			}
			result := runtime.call_callable_value_preserving_this_update(return_method, [
				value,
			], slot.delegate_iterator)!
			if runtime.throwing {
				slot.done = true
				slot.delegate_active = false
				return undefined_value()
			}
			if result.kind != .object {
				slot.done = true
				slot.delegate_active = false
				return runtime.throw_type_error('iterator return result is not an object')
			}
		}
	}
	if slot.frame_active {
		prepare_generator_abrupt_return(mut slot, value)
		return runtime.resume_generator_slot(mut slot, [])!
	}
	if slot.pending_yield_stmt {
		clear_generator_pending_yield_stmt(mut slot)
	}
	slot.done = true
	slot.delegate_active = false
	slot.delegate = []Value{}
	slot.delegate_at = 0
	return iterator_result(value, true)
}

fn (mut runtime Runtime) throw_generator_slot(mut slot GeneratorSlot, args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if slot.done {
		runtime.throwing = true
		runtime.throw_value = value
		return undefined_value()
	}
	if slot.delegate_active {
		throw_method := object_property_lookup(slot.delegate_iterator, 'throw')
		if throw_method.kind != .undefined {
			if !is_callable(throw_method) {
				slot.done = true
				slot.delegate_active = false
				return runtime.throw_type_error('iterator throw method is not callable')
			}
			result, updated_iterator := runtime.call_callable_value_with_this_result(throw_method, [
				value,
			], slot.delegate_iterator)!
			slot.delegate_iterator = updated_iterator
			if runtime.throwing {
				slot.done = true
				slot.delegate_active = false
				return undefined_value()
			}
			if result.kind != .object {
				return runtime.throw_type_error('iterator throw result is not an object')
			}
			if object_property_lookup(result, 'done').truthy() {
				slot.done = true
				slot.delegate_active = false
			}
			return result
		}
	}
	slot.done = true
	slot.delegate_active = false
	runtime.throwing = true
	runtime.throw_value = value
	return undefined_value()
}

fn (mut runtime Runtime) collect_generator_yields(body []Stmt) ![]Value {
	was_collecting := runtime.generator_collecting
	previous := runtime.generator_collected.clone()
	runtime.generator_collecting = true
	runtime.generator_collected = []Value{}
	for stmt in body {
		runtime.tick()!
		runtime.eval_stmt(stmt) or {
			runtime.generator_collecting = was_collecting
			runtime.generator_collected = previous
			return err
		}
		if runtime.returning || runtime.throwing || runtime.breaking || runtime.continuing {
			break
		}
	}
	result := runtime.generator_collected.clone()
	runtime.generator_collecting = was_collecting
	runtime.generator_collected = previous
	return result
}

fn (mut runtime Runtime) collect_generator_yield(stmt Stmt) !Value {
	if stmt.mode == 'delegate' {
		values := runtime.iterable_items_value(runtime.eval_expr(stmt.value)!)!
		runtime.generator_collected << values
		return if values.len > 0 { values[values.len - 1] } else { undefined_value() }
	}
	value := if stmt.value.kind == .empty {
		undefined_value()
	} else {
		runtime.eval_expr(stmt.value)!
	}
	runtime.generator_collected << value
	return value
}

fn generator_has_nested_yield(body []Stmt) bool {
	for stmt in body {
		if stmt_contains_yield(stmt, false) {
			return true
		}
	}
	return false
}

fn stmt_contains_yield(stmt Stmt, nested bool) bool {
	if stmt.kind == .yield_stmt {
		return nested
	}
	for child in stmt.body {
		if stmt_contains_yield(child, true) {
			return true
		}
	}
	for child in stmt.else_body {
		if stmt_contains_yield(child, true) {
			return true
		}
	}
	for child in stmt.init {
		if stmt_contains_yield(child, true) {
			return true
		}
	}
	for child in stmt.post {
		if stmt_contains_yield(child, true) {
			return true
		}
	}
	for item in stmt.cases {
		for child in item.body {
			if stmt_contains_yield(child, true) {
				return true
			}
		}
	}
	return false
}

fn (mut runtime Runtime) yield_generator_value(mut slot GeneratorSlot, has_closure bool, saved GeneratorControl, value Value) Value {
	runtime.persist_generator_scopes(mut slot)
	runtime.leave_generator_scopes(has_closure)
	runtime.restore_generator_control(saved, false)
	return iterator_result(value, false)
}

fn (mut runtime Runtime) persist_generator_scopes(mut slot GeneratorSlot) {
	body_index := runtime.scopes.len - 1
	param_index := runtime.scopes.len - 2
	closure_index := runtime.scopes.len - 3
	if closure_index >= 0 && runtime.scopes[closure_index].is_closure {
		slot.closure = runtime.scopes[closure_index].values.clone()
		runtime.sync_realm_global_closure(slot.closure)
	}
	slot.param_scope = clone_scope(runtime.scopes[param_index])
	slot.body_scope = clone_scope(runtime.scopes[body_index])
}

fn (mut runtime Runtime) leave_generator_scopes(has_closure bool) {
	runtime.scopes.delete(runtime.scopes.len - 1)
	runtime.scopes.delete(runtime.scopes.len - 1)
	if has_closure {
		runtime.scopes.delete(runtime.scopes.len - 1)
	}
}

fn (runtime Runtime) save_generator_control() GeneratorControl {
	return GeneratorControl{
		returning:    runtime.returning
		breaking:     runtime.breaking
		continuing:   runtime.continuing
		throwing:     runtime.throwing
		return_value: runtime.return_value
		throw_value:  runtime.throw_value
		loop_depth:   runtime.loop_depth
		strict_mode:  runtime.strict_mode
	}
}

fn (mut runtime Runtime) enter_generator_control(strict bool) {
	runtime.returning = false
	runtime.breaking = false
	runtime.continuing = false
	runtime.throwing = false
	runtime.return_value = undefined_value()
	runtime.throw_value = undefined_value()
	runtime.loop_depth = 0
	runtime.strict_mode = strict
	runtime.call_depth++
}

fn (mut runtime Runtime) restore_generator_control(saved GeneratorControl, keep_throwing bool) {
	runtime.returning = saved.returning
	runtime.breaking = saved.breaking
	runtime.continuing = saved.continuing
	if !keep_throwing {
		runtime.throwing = saved.throwing
		runtime.throw_value = saved.throw_value
	}
	runtime.return_value = saved.return_value
	runtime.loop_depth = saved.loop_depth
	runtime.strict_mode = saved.strict_mode
	runtime.call_depth--
}
