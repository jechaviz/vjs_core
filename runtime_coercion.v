module veloscript_core

fn (mut runtime Runtime) to_number_value(value Value) !f64 {
	primitive := runtime.to_primitive_value(value, 'number')!
	if runtime.throwing {
		return 0.0
	}
	if primitive.kind == .symbol {
		runtime.throw_type_error('Cannot convert a Symbol value to a number')
		return 0.0
	}
	return to_number(primitive)
}

fn (mut runtime Runtime) to_js_string_value(value Value) !string {
	primitive := runtime.to_primitive_value(value, 'string')!
	if runtime.throwing {
		return ''
	}
	if primitive.kind == .symbol {
		runtime.throw_type_error('Cannot convert a Symbol value to a string')
		return ''
	}
	return to_js_string(primitive)
}

fn (mut runtime Runtime) to_primitive_value(value Value, hint string) !Value {
	if is_primitive_value(value) {
		return value
	}
	exotic := object_property_lookup(value, property_key(symbol_to_primitive_value()))
	if is_callable(exotic) {
		primitive := runtime.call_callable_value(exotic, [string_value(hint)], value)!
		if runtime.throwing {
			return undefined_value()
		}
		if is_primitive_value(primitive) {
			return primitive
		}
		runtime.throw_type_error('Cannot convert object to primitive value')
		return undefined_value()
	}
	return runtime.ordinary_to_primitive_value(value, hint)
}

fn (mut runtime Runtime) ordinary_to_primitive_value(value Value, hint string) !Value {
	names := if hint == 'string' { ['toString', 'valueOf'] } else { ['valueOf', 'toString'] }
	mut saw_callable := false
	for name in names {
		method := object_property_lookup(value, name)
		if is_callable(method) {
			saw_callable = true
			primitive := runtime.call_callable_value(method, [], value)!
			if runtime.throwing {
				return undefined_value()
			}
			if is_primitive_value(primitive) {
				return primitive
			}
		}
	}
	if saw_callable {
		runtime.throw_type_error('Cannot convert object to primitive value')
		return undefined_value()
	}
	if hint == 'string' {
		return string_value(value.display())
	}
	return value
}

fn is_primitive_value(value Value) bool {
	return match value.kind {
		.undefined, .null, .boolean, .number, .bigint, .str, .symbol { true }
		else { false }
	}
}
