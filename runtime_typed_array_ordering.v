module vjs_core

import vnum

fn (mut runtime Runtime) typed_array_to_reversed_values(base Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.toReversed')!
	if runtime.throwing {
		return undefined_value()
	}
	mut items := runtime.typed_array_current_items(base)!
	for left := 0; left < items.len / 2; left++ {
		right := items.len - 1 - left
		tmp := items[left]
		items[left] = items[right]
		items[right] = tmp
	}
	return typed_array_value(base.text, items)
}

fn (mut runtime Runtime) typed_array_reverse(target Expr, base Value) !Value {
	result := runtime.typed_array_reverse_values(base)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.assign_typed_array_receiver(target, result)
	return result
}

fn (mut runtime Runtime) typed_array_reverse_values(base Value) !Value {
	runtime.typed_array_validate_write_target(base, 'TypedArray.prototype.reverse')!
	if runtime.throwing {
		return undefined_value()
	}
	mut items := runtime.typed_array_current_items(base)!
	for left := 0; left < items.len / 2; left++ {
		right := items.len - 1 - left
		tmp := items[left]
		items[left] = items[right]
		items[right] = tmp
	}
	result := runtime.typed_array_update_items_result(base, items)!
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = result
	return result
}

fn (mut runtime Runtime) typed_array_to_sorted(base Value, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_to_sorted_values(base, values)
}

fn (mut runtime Runtime) typed_array_to_sorted_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.toSorted')!
	if runtime.throwing {
		return undefined_value()
	}
	comparator := runtime.typed_array_sort_comparator(values)!
	if runtime.throwing {
		return undefined_value()
	}
	mut items := runtime.typed_array_current_items(base)!
	runtime.sort_typed_array_items(mut items, comparator)!
	if runtime.throwing {
		return undefined_value()
	}
	return typed_array_value(base.text, items)
}

fn (mut runtime Runtime) typed_array_sort(target Expr, base Value, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if runtime.throwing {
		return undefined_value()
	}
	result := runtime.typed_array_sort_values(base, values)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.assign_typed_array_receiver(target, result)
	return result
}

fn (mut runtime Runtime) typed_array_sort_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_write_target(base, 'TypedArray.prototype.sort')!
	if runtime.throwing {
		return undefined_value()
	}
	comparator := runtime.typed_array_sort_comparator(values)!
	if runtime.throwing {
		return undefined_value()
	}
	mut items := runtime.typed_array_current_items(base)!
	runtime.sort_typed_array_items(mut items, comparator)!
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.typed_array_view_out_of_bounds(base) {
		runtime.last_call_this_updated = true
		runtime.last_call_this_value = base
		return base
	}
	result := runtime.typed_array_update_items_result(base, items)!
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = result
	return result
}

fn (mut runtime Runtime) typed_array_with_value(target Expr, base Value, args []Expr) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.with')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	index_value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	if runtime.throwing {
		return undefined_value()
	}
	requested_index := runtime.array_splice_to_integer(index_value)!
	if runtime.throwing {
		return undefined_value()
	}
	value_arg := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
	if runtime.throwing {
		return undefined_value()
	}
	replacement := runtime.typed_array_coerce_element(base.text, value_arg)!
	if runtime.throwing {
		return undefined_value()
	}
	live_base := runtime.typed_array_live_receiver(target, base)
	return runtime.typed_array_with_result(live_base, length, requested_index, replacement)
}

fn (mut runtime Runtime) typed_array_with_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.with')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	index_value := if values.len > 0 { values[0] } else { undefined_value() }
	requested_index := runtime.array_splice_to_integer(index_value)!
	if runtime.throwing {
		return undefined_value()
	}
	value_arg := if values.len > 1 { values[1] } else { undefined_value() }
	replacement := runtime.typed_array_coerce_element(base.text, value_arg)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_with_result(base, length, requested_index, replacement)
}

fn (mut runtime Runtime) typed_array_with_result(base Value, length int, relative_index f64, replacement Value) !Value {
	actual_index := array_with_actual_index(relative_index, f64(length))
	current_length := runtime.typed_array_current_length(base)
	if actual_index < 0.0 || actual_index >= f64(current_length) {
		return runtime.throw_js_error('RangeError', 'TypedArray.prototype.with index out of range')
	}
	actual := int(actual_index)
	current_items := runtime.typed_array_current_items(base)!
	mut items := []Value{cap: length}
	for index in 0 .. length {
		if index == actual {
			items << replacement
		} else if index < current_items.len {
			items << current_items[index]
		} else {
			items << typed_array_element(base.text, undefined_value())!
		}
	}
	return typed_array_value(base.text, items)
}

fn (mut runtime Runtime) typed_array_sort_comparator(values []Value) !Value {
	if values.len == 0 || values[0].kind == .undefined {
		return undefined_value()
	}
	if !is_callable(values[0]) {
		return runtime.throw_type_error('TypedArray.prototype.sort comparator must be callable')
	}
	return values[0]
}

fn (mut runtime Runtime) sort_typed_array_items(mut items []Value, comparator Value) ! {
	if items.len < 2 {
		return
	}
	mut scratch := items.clone()
	mut width := 1
	for width < items.len {
		mut left := 0
		for left < items.len {
			mid := vnum.min_int(left + width, items.len)
			right := vnum.min_int(left + width + width, items.len)
			runtime.merge_typed_array_sort_run(items, mut scratch, left, mid, right, comparator)!
			if runtime.throwing {
				return
			}
			left += width + width
		}
		for index in 0 .. items.len {
			items[index] = scratch[index]
		}
		width *= 2
	}
}

fn (mut runtime Runtime) merge_typed_array_sort_run(source []Value, mut target []Value, left int, mid int, right int, comparator Value) ! {
	mut left_index := left
	mut right_index := mid
	for target_index in left .. right {
		if left_index >= mid {
			target[target_index] = source[right_index]
			right_index++
		} else if right_index >= right {
			target[target_index] = source[left_index]
			left_index++
		} else {
			compare := runtime.typed_array_sort_compare_values(source[right_index],
				source[left_index], comparator)!
			if runtime.throwing {
				return
			}
			if compare < 0 {
				target[target_index] = source[right_index]
				right_index++
			} else {
				target[target_index] = source[left_index]
				left_index++
			}
		}
	}
}

fn (mut runtime Runtime) typed_array_sort_compare_values(left Value, right Value, comparator Value) !f64 {
	if fast := runtime.typed_array_sort_fast_compare(comparator, left, right) {
		return fast
	}
	if is_callable(comparator) {
		result := runtime.call_callable_value(comparator, [left, right], undefined_value())!
		if runtime.throwing {
			return 0.0
		}
		number := runtime.to_number_value(result)!
		if runtime.throwing || is_nan_number(number) {
			return 0.0
		}
		return number
	}
	return typed_array_sort_default_compare_values(left, right)!
}

fn typed_array_sort_default_compare_values(left Value, right Value) !f64 {
	if left.kind == .bigint && right.kind == .bigint {
		left_int := to_bigint_i64(left)!
		right_int := to_bigint_i64(right)!
		if left_int < right_int {
			return -1.0
		}
		if left_int > right_int {
			return 1.0
		}
		return 0.0
	}
	left_number := to_number(left)
	right_number := to_number(right)
	left_nan := is_nan_number(left_number)
	right_nan := is_nan_number(right_number)
	if left_nan || right_nan {
		if left_nan && right_nan {
			return 0.0
		}
		if left_nan {
			return 1.0
		}
		return -1.0
	}
	if left_number == 0 && right_number == 0 {
		left_negative_zero := is_negative_zero_number(left_number)
		right_negative_zero := is_negative_zero_number(right_number)
		if left_negative_zero && !right_negative_zero {
			return -1.0
		}
		if !left_negative_zero && right_negative_zero {
			return 1.0
		}
		return 0.0
	}
	if left_number < right_number {
		return -1.0
	}
	if left_number > right_number {
		return 1.0
	}
	return 0.0
}
