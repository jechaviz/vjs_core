module veloscript_core

fn (mut runtime Runtime) queue_promise_thenable(slot int, value Value) !bool {
	then := runtime.promise_thenable_method(value)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(slot, thrown, true)!
		return true
	}
	if !is_callable(then) {
		return false
	}
	mut current := runtime.promise_slots[slot]
	if current.settled {
		return true
	}
	current.has_thenable = true
	current.thenable = value
	current.thenable_then = then
	has_waiters := current.reactions.len > 0
	runtime.promise_slots[slot] = current
	if has_waiters {
		runtime.flush_promise_thenable(slot)!
	}
	return true
}

fn (mut runtime Runtime) promise_thenable_method(value Value) !Value {
	if value.kind !in [.object, .array, .func, .native_func, .proxy] {
		return undefined_value()
	}
	return runtime.object_get_property_value(value, 'then')!
}

fn (mut runtime Runtime) flush_promise_thenable(slot int) ! {
	if slot < 0 || slot >= runtime.promise_slots.len {
		return error('invalid promise slot')
	}
	mut current := runtime.promise_slots[slot]
	if current.settled || !current.has_thenable {
		return
	}
	thenable := current.thenable
	then := current.thenable_then
	current.has_thenable = false
	current.thenable = undefined_value()
	current.thenable_then = undefined_value()
	runtime.promise_slots[slot] = current
	runtime.call_callable_value(then, [
		native_function_value(promise_resolve_native, slot),
		native_function_value(promise_reject_native, slot),
	], thenable)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(slot, thrown, true)!
		return
	}
	next := runtime.promise_slots[slot]
	if next.has_thenable && next.reactions.len > 0 {
		runtime.flush_promise_thenable(slot)!
	}
}
