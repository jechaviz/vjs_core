module veloscript_core

fn (mut runtime Runtime) to_number_value(value Value) !f64 {
	if value.kind == .symbol {
		runtime.throw_type_error('Cannot convert a Symbol value to a number')
		return 0.0
	}
	if value.kind == .object {
		method := object_property_lookup(value, 'valueOf')
		if is_callable(method) {
			primitive := runtime.call_callable_value(method, [], value)!
			if runtime.throwing {
				return 0.0
			}
			if primitive.kind != .object {
				return to_number(primitive)
			}
		}
		to_string := object_property_lookup(value, 'toString')
		if is_callable(to_string) {
			primitive := runtime.call_callable_value(to_string, [], value)!
			if runtime.throwing {
				return 0.0
			}
			if primitive.kind != .object {
				return to_number(primitive)
			}
		}
	}
	return to_number(value)
}

fn (mut runtime Runtime) to_js_string_value(value Value) !string {
	if value.kind == .symbol {
		runtime.throw_type_error('Cannot convert a Symbol value to a string')
		return ''
	}
	if value.kind == .object {
		method := object_property_lookup(value, 'toString')
		if is_callable(method) {
			primitive := runtime.call_callable_value(method, [], value)!
			if runtime.throwing {
				return ''
			}
			if primitive.kind != .object {
				return to_js_string(primitive)
			}
		}
		value_of := object_property_lookup(value, 'valueOf')
		if is_callable(value_of) {
			primitive := runtime.call_callable_value(value_of, [], value)!
			if runtime.throwing {
				return ''
			}
			if primitive.kind != .object {
				return to_js_string(primitive)
			}
		}
	}
	return to_js_string(value)
}
