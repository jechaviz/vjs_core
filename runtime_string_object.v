module veloscript_core

fn string_object_constructor_values(values []Value) Value {
	text := if values.len > 0 { to_js_string(values[0]) } else { '' }
	return object_value_with_prototype({}, primitive_wrapper_value_hidden(string_value(text)),
		builtin_string_prototype_object(), 'String')
}

fn (runtime Runtime) string_object_constructor_values(values []Value) Value {
	return runtime.string_object_constructor_values_for_realm(values, default_realm_name)
}

fn (runtime Runtime) string_object_constructor_values_for_realm(values []Value, realm string) Value {
	text := if values.len > 0 { to_js_string(values[0]) } else { '' }
	return object_value_with_prototype({}, primitive_wrapper_value_hidden(string_value(text)), runtime.constructor_prototype_for_realm('String',
		realm, builtin_string_prototype_object()), 'String')
}

fn string_object_virtual_property(value Value, key string) ?Value {
	if value.kind != .object || value.text != 'String' {
		return none
	}
	inner := primitive_wrapper_inner_value(value)
	if inner.kind != .str {
		return none
	}
	if key == 'length' {
		return number_value(string_utf16_len_fast(inner.text))
	}
	if !is_array_index_property_key(key) {
		return none
	}
	index := int(key.i64())
	units := utf16_code_units(inner.text)
	if index < 0 || index >= units.len {
		return none
	}
	return string_value(string_from_utf16_units([units[index]]))
}

fn string_object_virtual_own_property(value Value, key string) OwnProperty {
	property := string_object_virtual_property(value, key) or { return OwnProperty{} }
	return OwnProperty{
		exists:       true
		value:        property
		writable:     false
		enumerable:   key != 'length'
		configurable: false
	}
}

fn string_object_property_key(value Value) ?string {
	if value.kind != .object || value.text != 'String' {
		return none
	}
	inner := primitive_wrapper_inner_value(value)
	if inner.kind != .str {
		return none
	}
	return inner.text
}
