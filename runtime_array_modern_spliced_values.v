module veloscript_core

fn (mut runtime Runtime) array_to_spliced_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.toSpliced receiver is not object coercible')
	}
	length := runtime.array_like_length_number_value(receiver)!
	relative_start := if values.len > 0 {
		runtime.array_splice_to_integer(values[0])!
	} else {
		0.0
	}
	if runtime.throwing {
		return undefined_value()
	}
	actual_start := array_splice_actual_start(relative_start, length)
	insert_count := if values.len > 2 { values.len - 2 } else { 0 }
	actual_delete_count := runtime.array_to_spliced_delete_count(values, length, actual_start)!
	if runtime.throwing {
		return undefined_value()
	}
	new_length := length + f64(insert_count) - actual_delete_count
	if new_length > js_max_safe_integer {
		return runtime.throw_type_error('Array.prototype.toSpliced length exceeds safe integer')
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	mut result := runtime.array_copy_by_change_result(new_length, 'Array.prototype.toSpliced')!
	if runtime.throwing {
		return undefined_value()
	}
	mut index := 0.0
	for index < new_length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		item := if index < actual_start {
			runtime.array_copy_by_change_get(current_receiver, index)!
		} else if index < actual_start + f64(insert_count) {
			values[2 + int(index - actual_start)]
		} else {
			from_index := index + actual_delete_count - f64(insert_count)
			runtime.array_copy_by_change_get(current_receiver, from_index)!
		}
		if runtime.throwing {
			return undefined_value()
		}
		result = runtime.array_copy_by_change_set(result, index, item)!
		if runtime.throwing {
			return undefined_value()
		}
		index++
	}
	return runtime.array_set_constructed_length_number_or_throw(result, new_length)
}

fn (mut runtime Runtime) array_to_spliced_delete_count(values []Value, length f64, actual_start f64) !f64 {
	if values.len == 0 {
		return 0.0
	}
	if values.len == 1 {
		return length - actual_start
	}
	delete_count := runtime.array_splice_to_integer(values[1])!
	if runtime.throwing {
		return 0.0
	}
	return array_splice_clamp_delete_count(delete_count, length - actual_start)
}

fn reverse_values_in_place(mut items []Value) {
	for left := 0; left < items.len / 2; left++ {
		right := items.len - 1 - left
		tmp := items[left]
		items[left] = items[right]
		items[right] = tmp
	}
}
