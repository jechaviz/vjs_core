module veloscript_core

fn string_values_owned(values []string) []Value {
	mut items := []Value{cap: values.len}
	for value in values {
		items << string_value(value)
	}
	return items
}

fn string_values_with_symbols_owned(values []string, symbols []Value) []Value {
	mut items := []Value{cap: values.len + symbols.len}
	for value in values {
		items << string_value(value)
	}
	items << symbols
	return items
}

fn string_array_value_owned(values []string) Value {
	return array_value_owned(string_values_owned(values))
}
