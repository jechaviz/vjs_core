module veloscript_core

const async_function_flag = 'async'

fn is_async_function(func Value) bool {
	return func.kind == .func && func.flags == async_function_flag
}

fn (mut runtime Runtime) call_async_function_values(func Value, arg_values []Value, this_value Value) !Value {
	sync_func := async_sync_function_value(func)
	runtime.async_depth++
	result := runtime.call_user_function_values(sync_func, arg_values, this_value, false) or {
		runtime.async_depth--
		return runtime.settled_promise(string_value(err.msg()), true)
	}
	runtime.async_depth--
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		return runtime.settled_promise(thrown, true)
	}
	return runtime.promise_from_async_result(result)
}

fn async_sync_function_value(func Value) Value {
	mut sync_func := function_value_with_flags(func, '')
	mut hidden := sync_func.hidden.clone()
	hidden.delete(function_identity_key)
	return value_with_own_properties(sync_func, sync_func.fields, hidden)
}

fn (mut runtime Runtime) await_value(value Value) !Value {
	if value.kind != .promise {
		return value
	}
	slot := runtime.promise_slot(value)!
	if !slot.settled {
		if runtime.async_generator_depth > 0 {
			return undefined_value()
		}
		return error('await pending promise is not supported by deterministic async seed')
	}
	if slot.rejected {
		runtime.throwing = true
		runtime.throw_value = slot.value
		return undefined_value()
	}
	return slot.value
}

fn (mut runtime Runtime) await_iteration_values(iterable Value) ![]Value {
	items := runtime.iterable_items_value(iterable)!
	mut values := []Value{cap: items.len}
	for item in items {
		values << runtime.await_value(item)!
		if runtime.throwing {
			break
		}
	}
	return values
}

fn (mut runtime Runtime) promise_from_async_result(value Value) !Value {
	if value.kind != .promise {
		return runtime.settled_promise(value, false)
	}
	child := runtime.add_pending_promise_slot()
	runtime.adopt_promise(child, value)!
	return promise_value(child)
}
