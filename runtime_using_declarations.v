module veloscript_core

fn (mut runtime Runtime) declare_using(name string, value Value) !Value {
	runtime.declare_const(name, value)
	runtime.register_using_disposable(value)!
	return value
}

fn (mut runtime Runtime) declare_await_using(name string, value Value) !Value {
	runtime.declare_const(name, value)
	runtime.register_await_using_disposable(value)!
	return value
}

fn (mut runtime Runtime) register_using_disposable(value Value) ! {
	runtime.register_disposable_binding(value, false)!
}

fn (mut runtime Runtime) register_await_using_disposable(value Value) ! {
	runtime.register_disposable_binding(value, true)!
}

fn (mut runtime Runtime) register_disposable_binding(value Value, async_dispose bool) ! {
	if value.kind == .undefined || value.kind == .null {
		return
	}
	if !is_constructor_return_object(value) {
		runtime.throw_type_error('using declaration value is not disposable')
		return
	}
	disposer := if async_dispose {
		runtime.await_using_disposer(value)!
	} else {
		runtime.object_get_property_value(value, property_key(symbol_dispose_value()))!
	}
	if runtime.throwing {
		return
	}
	if disposer.kind == .undefined || disposer.kind == .null {
		runtime.throw_type_error('using declaration value is not disposable')
		return
	}
	if !is_callable(disposer) {
		runtime.throw_type_error('using declaration dispose method is not callable')
		return
	}
	if runtime.scopes.len == 0 {
		runtime.scopes << Scope{
			disposable_start: runtime.using_disposables.len
		}
	}
	runtime.using_disposables << array_value([value, disposer, bool_value(async_dispose)])
}

fn (mut runtime Runtime) await_using_disposer(value Value) !Value {
	async_disposer := runtime.object_get_property_value(value,
		property_key(symbol_async_dispose_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if async_disposer.kind != .undefined && async_disposer.kind != .null {
		return async_disposer
	}
	return runtime.object_get_property_value(value, property_key(symbol_dispose_value()))
}

fn (mut runtime Runtime) dispose_scope_resources(scope_index int) ! {
	if scope_index < 0 || scope_index >= runtime.scopes.len {
		return
	}
	start := runtime.scopes[scope_index].disposable_start
	if start < 0 || start > runtime.using_disposables.len {
		return
	}
	mut entries := []Value{cap: runtime.using_disposables.len - start}
	for index in start .. runtime.using_disposables.len {
		entries << runtime.using_disposables[index]
	}
	if entries.len == 0 {
		return
	}
	runtime.using_disposables.trim(start)
	mut prior_throwing := runtime.throwing
	mut completion := runtime.throw_value
	for offset in 0 .. entries.len {
		entry := entries[entries.len - 1 - offset]
		runtime.call_using_disposable(entry)!
		if runtime.throwing {
			thrown := runtime.throw_value
			runtime.throwing = false
			runtime.throw_value = undefined_value()
			if prior_throwing {
				completion = runtime.suppressed_error_object_value_from_values([
					thrown,
					completion,
				])!
			} else {
				completion = thrown
				prior_throwing = true
			}
		}
	}
	if prior_throwing {
		runtime.throwing = true
		runtime.throw_value = completion
	}
}

fn (mut runtime Runtime) call_using_disposable(entry Value) ! {
	if entry.kind != .array || entry.items.len < 2 {
		return
	}
	result := runtime.call_callable_value(entry.items[1], [], entry.items[0])!
	if entry.items.len > 2 && entry.items[2].truthy() {
		runtime.await_value(result)!
	}
}
