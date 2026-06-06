module veloscript_core

const null_prototype_object_key = '[[VeloscriptNullPrototype]]'

struct OrdinaryPrimitiveAttempt {
	found bool
	value Value
}

fn (mut runtime Runtime) to_number_value(value Value) !f64 {
	primitive := runtime.to_primitive_value(value, 'number')!
	if runtime.throwing {
		return 0.0
	}
	if primitive.kind == .symbol {
		runtime.throw_type_error('Cannot convert a Symbol value to a number')
		return 0.0
	}
	if primitive.kind == .bigint {
		runtime.throw_type_error('Cannot convert a BigInt value to a number')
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

fn (mut runtime Runtime) property_key_value(value Value) !string {
	primitive := runtime.to_primitive_value(value, 'string')!
	if runtime.throwing {
		return ''
	}
	if primitive.kind == .symbol {
		return property_key(primitive)
	}
	return to_js_string(primitive)
}

fn (mut runtime Runtime) to_primitive_value(value Value, hint string) !Value {
	if is_primitive_value(value) {
		return value
	}
	exotic := runtime.object_get_property_value(value, property_key(symbol_to_primitive_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if !exotic.is_nullish() && !is_callable(exotic) {
		runtime.throw_type_error('@@toPrimitive is not callable')
		return undefined_value()
	}
	if is_callable(exotic) {
		primitive := runtime.call_callable_value_preserving_this_update(exotic, [
			string_value(hint),
		], value)!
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
	first_name := if hint == 'string' { 'toString' } else { 'valueOf' }
	second_name := if hint == 'string' { 'valueOf' } else { 'toString' }
	first := runtime.ordinary_to_primitive_attempt(value, first_name)!
	if runtime.throwing {
		return undefined_value()
	}
	if first.found {
		return first.value
	}
	second := runtime.ordinary_to_primitive_attempt(value, second_name)!
	if runtime.throwing {
		return undefined_value()
	}
	if second.found {
		return second.value
	}
	if ordinary_object_uses_default_object_to_string(value) {
		return string_value('[object Object]')
	}
	if value.kind in [.func, .native_func] {
		return string_value(value.display())
	}
	runtime.throw_type_error('Cannot convert object to primitive value')
	return undefined_value()
}

fn (mut runtime Runtime) ordinary_to_primitive_attempt(value Value, name string) !OrdinaryPrimitiveAttempt {
	method := runtime.ordinary_to_primitive_method(value, name)!
	if runtime.throwing || !is_callable(method) {
		return OrdinaryPrimitiveAttempt{}
	}
	primitive := runtime.call_callable_value_preserving_this_update(method, [], value)!
	if runtime.throwing || !is_primitive_value(primitive) {
		return OrdinaryPrimitiveAttempt{}
	}
	return OrdinaryPrimitiveAttempt{
		found: true
		value: primitive
	}
}

fn (mut runtime Runtime) ordinary_to_primitive_method(value Value, name string) !Value {
	if object_property_lookup(value, null_prototype_object_key).truthy() {
		return object_property_lookup(value, name)
	}
	method := runtime.object_get_property_value(value, name)!
	if runtime.throwing || method.kind != .undefined {
		return method
	}
	return runtime.lazy_bigint_wrapper_ordinary_method(value, name)
}

fn (mut runtime Runtime) lazy_bigint_wrapper_ordinary_method(value Value, name string) Value {
	if value.kind != .object || value.text != 'BigInt' {
		return undefined_value()
	}
	prototype := runtime.live_stored_prototype(value) or { return undefined_value() }
	if !bigint_prototype_is_reference(prototype) || stored_own_property_exists(prototype, name)
		|| lazy_own_property_deleted(prototype, name) {
		return undefined_value()
	}
	return bigint_prototype_member_value(name)
}

fn ordinary_object_uses_default_object_to_string(value Value) bool {
	if value.kind != .object || value.text != '' {
		return false
	}
	if object_property_lookup(value, null_prototype_object_key).truthy() {
		return false
	}
	if stored_own_property_exists(value, 'valueOf') || stored_own_property_exists(value, 'toString') {
		return false
	}
	return true
}

fn is_primitive_value(value Value) bool {
	return match value.kind {
		.undefined, .null, .boolean, .number, .bigint, .str, .symbol { true }
		else { false }
	}
}
