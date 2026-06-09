module veloscript_core

fn number_object_constructor_values(values []Value) Value {
	return object_value_with_prototype({},
		primitive_wrapper_value_hidden(number_constructor_number_value(values)),
		builtin_number_prototype_object(), 'Number')
}

fn (runtime Runtime) number_object_constructor_values(values []Value) Value {
	return runtime.number_object_constructor_values_for_realm(values, default_realm_name)
}

fn (runtime Runtime) number_object_constructor_values_for_realm(values []Value, realm string) Value {
	return object_value_with_prototype({},
		primitive_wrapper_value_hidden(number_constructor_number_value(values)), runtime.constructor_prototype_for_realm('Number',
		realm, builtin_number_prototype_object()), 'Number')
}

fn (mut runtime Runtime) number_object_constructor_values_js(values []Value) !Value {
	return runtime.number_object_constructor_values_for_realm_js(values, default_realm_name)
}

fn (mut runtime Runtime) number_object_constructor_values_for_realm_js(values []Value, realm string) !Value {
	number := runtime.number_constructor_number_value_js(values)!
	if runtime.throwing {
		return undefined_value()
	}
	return object_value_with_prototype({}, primitive_wrapper_value_hidden(number_value(number)), runtime.constructor_prototype_for_realm('Number',
		realm, builtin_number_prototype_object()), 'Number')
}

fn number_constructor_number_value(values []Value) Value {
	if values.len == 0 {
		return number_value(0.0)
	}
	return number_value(to_number(values[0]))
}

fn (mut runtime Runtime) number_constructor_number_value_js(values []Value) !f64 {
	if values.len == 0 {
		return 0.0
	}
	value := values[0]
	if value.kind == .bigint {
		return to_number(value)
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0.0
	}
	return number
}

fn number_object_property_key(value Value) ?string {
	if value.kind != .object || value.text != 'Number' {
		return none
	}
	inner := primitive_wrapper_inner_value(value)
	if inner.kind != .number {
		return none
	}
	return trim_number(inner.number)
}
