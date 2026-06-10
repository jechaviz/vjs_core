module veloscript_core

fn (mut runtime Runtime) array_to_reversed_values(receiver Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.toReversed receiver is not object coercible')
	}
	length := runtime.array_like_length_number_value(receiver)!
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	mut result := runtime.array_copy_by_change_result(length, 'Array.prototype.toReversed')!
	if runtime.throwing {
		return undefined_value()
	}
	mut index := 0.0
	for index < length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		from_index := length - index - 1.0
		item := runtime.array_copy_by_change_get(current_receiver, from_index)!
		if runtime.throwing {
			return undefined_value()
		}
		result = runtime.array_copy_by_change_set(result, index, item)!
		if runtime.throwing {
			return undefined_value()
		}
		index++
	}
	return runtime.array_set_constructed_length_number_or_throw(result, length)
}

fn (mut runtime Runtime) array_to_sorted_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.toSorted receiver is not object coercible')
	}
	comparator := if values.len > 0 { values[0] } else { undefined_value() }
	if comparator.kind != .undefined && comparator.kind != .func {
		return runtime.throw_type_error('Array.prototype.toSorted comparator must be a function')
	}
	length := runtime.array_like_length_number_value(receiver)!
	items := runtime.array_copy_by_change_items(receiver, length, 'Array.prototype.toSorted')!
	if runtime.throwing {
		return undefined_value()
	}
	mut sorted := items.clone()
	runtime.sort_array_items(mut sorted, comparator)!
	return array_value_preserve_metadata_with_length_number(runtime.array_value(sorted), sorted,
		length)
}

fn (mut runtime Runtime) array_with_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.with receiver is not object coercible')
	}
	length := runtime.array_like_length_number_value(receiver)!
	index_value := if values.len > 0 { values[0] } else { undefined_value() }
	requested_index := runtime.array_splice_to_integer(index_value)!
	if runtime.throwing {
		return undefined_value()
	}
	actual_index := array_with_actual_index(requested_index, length)
	if actual_index < 0.0 || actual_index >= length {
		return runtime.throw_js_error('RangeError', 'Array.prototype.with index out of range')
	}
	replacement := if values.len > 1 { values[1] } else { undefined_value() }
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	mut result := runtime.array_copy_by_change_result(length, 'Array.prototype.with')!
	if runtime.throwing {
		return undefined_value()
	}
	mut index := 0.0
	for index < length {
		item := if index == actual_index {
			replacement
		} else {
			current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
			runtime.array_copy_by_change_get(current_receiver, index)!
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
	return runtime.array_set_constructed_length_number_or_throw(result, length)
}

fn (mut runtime Runtime) array_copy_by_change_items(receiver Value, length f64, method string) ![]Value {
	if length > js_max_array_length {
		runtime.throw_js_error('RangeError', '${method} result length exceeds array limit')
		return []Value{}
	}
	if length > f64(runtime.policy.max_array_items) {
		runtime.throw_js_error('RangeError', '${method} result length exceeds runtime limit')
		return []Value{}
	}
	receiver_ref := runtime.array_callback_receiver_ref(receiver)
	mut items := []Value{cap: int(length)}
	mut index := 0.0
	for index < length {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		items << runtime.array_copy_by_change_get(current_receiver, index)!
		if runtime.throwing {
			return []Value{}
		}
		index++
	}
	return items
}
