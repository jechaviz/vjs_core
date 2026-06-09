module veloscript_core

fn boolean_object_constructor_values(values []Value) Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return object_value_with_prototype({},
		primitive_wrapper_value_hidden(bool_value(value.truthy())),
		builtin_boolean_prototype_object(), 'Boolean')
}

fn (runtime Runtime) boolean_object_constructor_values(values []Value) Value {
	return runtime.boolean_object_constructor_values_for_realm(values, default_realm_name)
}

fn (runtime Runtime) boolean_object_constructor_values_for_realm(values []Value, realm string) Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return object_value_with_prototype({},
		primitive_wrapper_value_hidden(bool_value(value.truthy())), runtime.constructor_prototype_for_realm('Boolean',
		realm, builtin_boolean_prototype_object()), 'Boolean')
}

fn boolean_constructor_is_lazy(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Boolean'
}

fn boolean_constructor_static_property_value(key string) Value {
	return match key {
		'prototype' { builtin_boolean_prototype_reference() }
		else { undefined_value() }
	}
}

fn boolean_constructor_static_has_property(key string) bool {
	return key == 'prototype'
}

fn boolean_constructor_static_property_names() []string {
	return ['prototype']
}

fn boolean_object_property_key(value Value) ?string {
	if value.kind != .object || value.text != 'Boolean' {
		return none
	}
	inner := primitive_wrapper_inner_value(value)
	if inner.kind != .boolean {
		return none
	}
	return if inner.boolean { 'true' } else { 'false' }
}
