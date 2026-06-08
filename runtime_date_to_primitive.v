module veloscript_core

const date_symbol_to_primitive_native_name = '[Symbol.toPrimitive]'

fn date_symbol_to_primitive_key() string {
	return property_key(symbol_to_primitive_value())
}

fn date_symbol_to_primitive_member_value() Value {
	return date_prototype_native_function(date_symbol_to_primitive_native_name, 1)
}

fn (mut runtime Runtime) date_to_primitive_value(receiver Value, values []Value) !Value {
	if !is_ecmascript_object_value(receiver) {
		return runtime.throw_type_error('Date.prototype[Symbol.toPrimitive] receiver is not object')
	}
	hint := if values.len > 0 && values[0].kind == .str { values[0].text } else { '' }
	if hint !in ['default', 'number', 'string'] {
		return runtime.throw_type_error('Date.prototype[Symbol.toPrimitive] hint is invalid')
	}
	ordinary_hint := if hint == 'number' { 'number' } else { 'string' }
	return runtime.ordinary_to_primitive_value(receiver, ordinary_hint)
}
