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
	if value.kind == .undefined || value.kind == .null {
		return
	}
	if !is_constructor_return_object(value) {
		runtime.throw_type_error('using declaration value is not disposable')
		return
	}
	disposer := runtime.object_get_property_value(value, property_key(symbol_dispose_value()))!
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
		runtime.scopes << Scope{}
	}
	last := runtime.scopes.len - 1
	runtime.scopes[last].disposables << array_value([value, disposer])
}

fn (mut runtime Runtime) register_await_using_disposable(value Value) ! {
	if value.kind == .undefined || value.kind == .null {
		return
	}
	if !is_constructor_return_object(value) {
		runtime.throw_type_error('await using declaration value is not disposable')
		return
	}
	mut disposer := runtime.object_get_property_value(value,
		property_key(symbol_async_dispose_value()))!
	if runtime.throwing {
		return
	}
	if disposer.kind == .undefined || disposer.kind == .null {
		disposer = runtime.object_get_property_value(value, property_key(symbol_dispose_value()))!
		if runtime.throwing {
			return
		}
	}
	if disposer.kind == .undefined || disposer.kind == .null {
		runtime.throw_type_error('await using declaration value is not disposable')
		return
	}
	if !is_callable(disposer) {
		runtime.throw_type_error('await using declaration dispose method is not callable')
		return
	}
	if runtime.scopes.len == 0 {
		runtime.scopes << Scope{}
	}
	last := runtime.scopes.len - 1
	runtime.scopes[last].disposables << array_value([value, disposer, string_value('async')])
}

fn (mut runtime Runtime) dispose_scope_resources(scope_index int) ! {
	if scope_index < 0 || scope_index >= runtime.scopes.len {
		return
	}
	entries := runtime.scopes[scope_index].disposables.clone()
	if entries.len == 0 {
		return
	}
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
	runtime.scopes[scope_index].disposables = []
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
	if entry.items.len >= 3 && entry.items[2].display() == 'async' {
		_ = runtime.await_value(result)!
	}
}
