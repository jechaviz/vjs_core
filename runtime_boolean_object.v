module veloscript_core

fn boolean_object_constructor_values(values []Value) Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return object_value_with_text({
		'value': bool_value(value.truthy())
	}, 'Boolean')
}

fn boolean_object_property_key(value Value) ?string {
	if value.kind != .object || value.text != 'Boolean' {
		return none
	}
	inner := object_property_lookup(value, 'value')
	if inner.kind != .boolean {
		return none
	}
	return if inner.boolean { 'true' } else { 'false' }
}
