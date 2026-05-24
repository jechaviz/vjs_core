module veloscript_core

import math

fn (mut runtime Runtime) array_at_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.at receiver is not object coercible')
	}
	length := runtime.array_like_length_value(receiver)!
	index_number := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	real_index := relative_index(int(math.trunc(index_number)), length)
	if real_index < 0 || real_index >= length {
		return undefined_value()
	}
	return runtime.array_like_index_value(receiver, real_index)
}

fn (mut runtime Runtime) array_index_of_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.indexOf receiver is not object coercible')
	}
	length := runtime.array_like_length_value(receiver)!
	needle := if values.len > 0 { values[0] } else { undefined_value() }
	from_number := if values.len > 1 { runtime.to_number_value(values[1])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	start := array_forward_start_index(from_number, length)
	for index in start .. length {
		if strict_equal(runtime.array_like_index_value(receiver, index)!, needle) {
			return number_value(index)
		}
	}
	return number_value(-1)
}

fn (mut runtime Runtime) array_last_index_of_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.lastIndexOf receiver is not object coercible')
	}
	length := runtime.array_like_length_value(receiver)!
	needle := if values.len > 0 { values[0] } else { undefined_value() }
	from_number := if values.len > 1 { runtime.to_number_value(values[1])! } else { f64(length - 1) }
	if runtime.throwing {
		return undefined_value()
	}
	mut index := array_backward_start_index(from_number, length)
	for index >= 0 {
		if strict_equal(runtime.array_like_index_value(receiver, index)!, needle) {
			return number_value(index)
		}
		if index == 0 {
			break
		}
		index--
	}
	return number_value(-1)
}

fn (mut runtime Runtime) array_keys_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.keys receiver is not object coercible')
	}
	return array_index_keys(runtime.array_like_length_value(receiver)!)
}

fn (mut runtime Runtime) array_values_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.values receiver is not object coercible')
	}
	return array_value(runtime.array_like_items_value(receiver)!)
}

fn (mut runtime Runtime) array_entries_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.entries receiver is not object coercible')
	}
	return array_index_entries(runtime.array_like_items_value(receiver)!)
}

fn (mut runtime Runtime) array_to_reversed_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.toReversed receiver is not object coercible')
	}
	mut items := runtime.array_like_items_value(receiver)!
	reverse_values_in_place(mut items)
	return array_value(items)
}

fn (mut runtime Runtime) array_to_sorted_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.toSorted receiver is not object coercible')
	}
	comparator := if values.len > 0 { values[0] } else { undefined_value() }
	if comparator.kind != .undefined && comparator.kind != .func {
		return error('array toSorted comparator must be a function')
	}
	mut items := runtime.array_like_items_value(receiver)!
	runtime.sort_array_items(mut items, comparator)!
	return array_value(items)
}

fn (mut runtime Runtime) array_with_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.with receiver is not object coercible')
	}
	if values.len < 2 {
		return error('array with requires index and value')
	}
	mut items := runtime.array_like_items_value(receiver)!
	index_number := runtime.to_number_value(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	index := relative_index(int(math.trunc(index_number)), items.len)
	if index < 0 || index >= items.len {
		return error('array with index out of range')
	}
	items[index] = values[1]
	return array_value(items)
}

fn (mut runtime Runtime) array_to_spliced_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return error('Array.prototype.toSpliced receiver is not object coercible')
	}
	base_items := runtime.array_like_items_value(receiver)!
	mut start := 0
	if values.len > 0 {
		start = int(math.trunc(runtime.to_number_value(values[0])!))
	}
	actual_start := clamp_index(start, base_items.len)
	mut delete_count := base_items.len - actual_start
	if values.len > 1 {
		delete_count = clamp_delete_count(int(math.trunc(runtime.to_number_value(values[1])!)),
			base_items.len - actual_start)
	}
	mut items := []Value{cap: base_items.len - delete_count + max_int(values.len - 2, 0)}
	items << base_items[..actual_start]
	if values.len > 2 {
		items << values[2..]
	}
	tail := actual_start + delete_count
	if tail < base_items.len {
		items << base_items[tail..]
	}
	return array_value(items)
}

fn reverse_values_in_place(mut items []Value) {
	for left := 0; left < items.len / 2; left++ {
		right := items.len - 1 - left
		tmp := items[left]
		items[left] = items[right]
		items[right] = tmp
	}
}
