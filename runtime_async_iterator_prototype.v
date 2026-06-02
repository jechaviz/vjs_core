module veloscript_core

fn (mut runtime Runtime) call_async_iterator_async_dispose_with_receiver(receiver Value) !Value {
	return_method := runtime.object_get_property_value(receiver, 'return')!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		return runtime.settled_promise(thrown, true)
	}
	if return_method.is_nullish() {
		return runtime.settled_promise(undefined_value(), false)
	}
	if !is_callable(return_method) {
		return runtime.settled_promise(error_object_value('TypeError',
			string_value('AsyncIterator.prototype[Symbol.asyncDispose] return is not callable')), true)
	}
	result := runtime.call_callable_value_preserving_this_update(return_method, [undefined_value()],
		receiver)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		return runtime.settled_promise(thrown, true)
	}
	if result.kind == .promise {
		slot := runtime.promise_slot_index(result)!
		return runtime.promise_then_values(slot, [
			async_iterator_dispose_unwrap_function(),
			undefined_value(),
		])
	}
	return runtime.settled_promise(undefined_value(), false)
}

fn async_iterator_dispose_unwrap_function() Value {
	return function_value_with_closure([], [], '', [
		Stmt{
			kind: .return_stmt
		},
	], {})
}
