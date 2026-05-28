module veloscript_core

fn array_index_keys(length int) Value {
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << number_value(index)
	}
	return array_value(items)
}

fn array_index_entries(items []Value) Value {
	mut entries := []Value{cap: items.len}
	for index, item in items {
		entries << array_value([number_value(index), item])
	}
	return array_value(entries)
}

fn min_int(left int, right int) int {
	if left < right {
		return left
	}
	return right
}

fn max_int(left int, right int) int {
	if left > right {
		return left
	}
	return right
}
