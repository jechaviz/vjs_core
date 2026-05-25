module veloscript_core

fn string_object_constructor_values(values []Value) Value {
	text := if values.len > 0 { to_js_string(values[0]) } else { '' }
	return object_value_with_prototype({
		'value': string_value(text)
	}, {}, builtin_string_prototype_object(), 'String')
}

fn (runtime Runtime) string_object_constructor_values(values []Value) Value {
	text := if values.len > 0 { to_js_string(values[0]) } else { '' }
	return object_value_with_prototype({
		'value': string_value(text)
	}, {}, runtime.current_constructor_prototype('String', builtin_string_prototype_object()),
		'String')
}

fn string_object_virtual_property(value Value, key string) ?Value {
	if value.kind != .object || value.text != 'String' {
		return none
	}
	inner := value.fields['value'] or { value.hidden['value'] or { return none } }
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

fn string_object_property_key(value Value) ?string {
	if value.kind != .object || value.text != 'String' {
		return none
	}
	inner := object_property_lookup(value, 'value')
	if inner.kind != .str {
		return none
	}
	return inner.text
}
