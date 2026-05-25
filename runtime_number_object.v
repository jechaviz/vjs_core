module veloscript_core

fn number_object_constructor_values(values []Value) Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return object_value_with_prototype({
		'value': number_value(to_number(value))
	}, {}, builtin_number_prototype_object(), 'Number')
}

fn (runtime Runtime) number_object_constructor_values(values []Value) Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return object_value_with_prototype({
		'value': number_value(to_number(value))
	}, {}, runtime.current_constructor_prototype('Number', builtin_number_prototype_object()),
		'Number')
}

fn number_object_property_key(value Value) ?string {
	if value.kind != .object || value.text != 'Number' {
		return none
	}
	inner := object_property_lookup(value, 'value')
	if inner.kind != .number {
		return none
	}
	return trim_number(inner.number)
}
