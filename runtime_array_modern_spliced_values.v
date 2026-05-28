module veloscript_core

import math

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
