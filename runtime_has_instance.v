module veloscript_core

fn (mut runtime Runtime) instanceof_value(left Value, right Value) !Value {
	method := runtime.object_get_property_value(right, property_key(symbol_has_instance_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if !method.is_nullish() {
		if !is_callable(method) {
			return runtime.throw_type_error('Symbol.hasInstance method is not callable')
		}
		result := runtime.call_callable_value(method, [left], right)!
		if runtime.throwing {
			return undefined_value()
		}
		return bool_value(result.truthy())
	}
	if !is_callable(right) {
		return runtime.throw_type_error('right side of instanceof is not callable')
	}
	return bool_value(runtime.ordinary_has_instance(right, left)!)
}

fn (mut runtime Runtime) ordinary_has_instance(constructor Value, object Value) !bool {
	if !is_callable(constructor) {
		return false
	}
	if is_bound_function(constructor) {
		target := runtime.bound_function_target(constructor)!
		result := runtime.instanceof_value(object, target)!
		if runtime.throwing {
			return false
		}
		return result.truthy()
	}
	if !is_ecmascript_object_value(object) {
		return false
	}
	prototype := runtime.object_get_property_value(constructor, 'prototype')!
	if runtime.throwing {
		return false
	}
	if !is_object_like_prototype(prototype) {
		runtime.throw_type_error('Function has non-object prototype')
		return false
	}
	return runtime.runtime_prototype_chain_contains(prototype, object)!
}

fn (mut runtime Runtime) bound_function_target(func Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.bound_functions.len {
		return error('invalid bound function slot')
	}
	return runtime.bound_functions[slot].target
}

fn (mut runtime Runtime) runtime_prototype_chain_contains(prototype Value, object Value) !bool {
	mut cursor := object
	for _ in 0 .. 1024 {
		parent := runtime.runtime_get_prototype_of_value(cursor)!
		if runtime.throwing {
			return false
		}
		if parent.kind == .null {
			return false
		}
		if same_prototype_reference(parent, prototype) {
			return true
		}
		if !is_object_like_prototype(parent) {
			return false
		}
		cursor = parent
	}
	return false
}

fn (mut runtime Runtime) runtime_get_prototype_of_value(value Value) !Value {
	if value.kind == .proxy {
		return runtime.proxy_get_prototype(value)!
	}
	if value.kind == .regexp {
		if prototype := runtime.live_stored_prototype(value) {
			return prototype
		}
		return runtime.current_constructor_prototype('RegExp', builtin_regexp_prototype_object())
	}
	if value.kind == .promise {
		if prototype := runtime.live_stored_prototype(value) {
			return prototype
		}
		return runtime.current_constructor_prototype('Promise', builtin_promise_prototype_object())
	}
	if value.kind == .date {
		if prototype := runtime.live_stored_prototype(value) {
			return prototype
		}
		return runtime.current_constructor_prototype('Date', builtin_date_prototype_object())
	}
	if value.kind == .object {
		if default_prototype := primitive_wrapper_default_prototype(value.text) {
			if prototype := runtime.live_stored_prototype(value) {
				return prototype
			}
			return runtime.current_constructor_prototype(value.text, default_prototype)
		}
	}
	return runtime.object_get_prototype_of_values([value])
}

fn primitive_wrapper_default_prototype(name string) ?Value {
	return match name {
		'Boolean' { builtin_boolean_prototype_object() }
		'Number' { builtin_number_prototype_object() }
		'String' { builtin_string_prototype_object() }
		'BigInt' { builtin_bigint_prototype_object() }
		'Symbol' { builtin_symbol_prototype_object() }
		else { none }
	}
}

fn (mut runtime Runtime) proxy_get_prototype(base Value) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	target := runtime.proxy_target_live(base)
	handler := proxy_handler(base)
	trap := runtime.proxy_trap_value(handler, 'getPrototypeOf')!
	if is_proxy_trap_callable(trap) {
		result := runtime.call_proxy_trap_value(trap, [target])!
		if runtime.throwing {
			return undefined_value()
		}
		if result.kind == .null || is_object_like_prototype(result) {
			return result
		}
		return runtime.throw_type_error('Proxy getPrototypeOf trap returned non-object')
	}
	return runtime.runtime_get_prototype_of_value(target)
}
