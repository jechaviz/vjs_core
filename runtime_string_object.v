module veloscript_core

fn string_object_constructor_values(values []Value) Value {
	text := if values.len > 0 { to_js_string(values[0]) } else { '' }
	return object_value_with_text({
		'value': string_value(text)
	}, 'String')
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
