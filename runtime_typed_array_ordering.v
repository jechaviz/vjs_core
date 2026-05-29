module veloscript_core

fn typed_array_to_reversed(base Value) Value {
	mut items := base.items.clone()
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
	mut comparator := undefined_value()
	if args.len > 0 {
		comparator = runtime.eval_expr(args[0])!
		if comparator.kind != .undefined && comparator.kind != .func {
			return error('typed array toSorted comparator must be a function')
		}
	}
	mut items := base.items.clone()
	runtime.sort_typed_array_items(mut items, comparator)!
	return typed_array_value(base.text, items)
}

fn (mut runtime Runtime) typed_array_sort(target Expr, base Value, args []Expr) !Value {
	runtime.typed_array_validate_write_target(base, 'TypedArray.prototype.sort')!
	if runtime.throwing {
		return undefined_value()
	}
	mut comparator := undefined_value()
	if args.len > 0 {
		comparator = runtime.eval_expr(args[0])!
		if runtime.throwing {
			return undefined_value()
		}
		if comparator.kind != .undefined && comparator.kind != .func {
			return runtime.throw_type_error('TypedArray.prototype.sort comparator must be a function')
		}
	}
	mut items := runtime.typed_array_current_items(base)!
	runtime.sort_typed_array_items(mut items, comparator)!
	result := runtime.typed_array_update_items_result(base, items)!
	runtime.assign_typed_array_receiver(target, result)
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = result
	return result
}

fn (mut runtime Runtime) typed_array_with_value(base Value, args []Expr) !Value {
	if args.len < 2 {
		return error('typed array with requires index and value')
	}
	index := relative_index(int(to_number(runtime.eval_expr(args[0])!)), base.items.len)
	if index < 0 || index >= base.items.len {
		return error('typed array with index out of range')
	}
	mut items := base.items.clone()
	items[index] = runtime.typed_array_coerce_element(base.text, runtime.eval_expr(args[1])!)!
	return typed_array_value(base.text, items)
}

fn (mut runtime Runtime) sort_typed_array_items(mut items []Value, comparator Value) ! {
	for index in 1 .. items.len {
		current := items[index]
		mut cursor := index - 1
		for cursor >= 0 {
			if !runtime.typed_array_sort_should_swap(items[cursor], current, comparator)! {
				break
			}
			items[cursor + 1] = items[cursor]
			if cursor == 0 {
				cursor = -1
			} else {
				cursor--
			}
		}
		items[cursor + 1] = current
	}
}

fn (mut runtime Runtime) typed_array_sort_should_swap(left Value, right Value, comparator Value) !bool {
	if comparator.kind == .func {
		result := runtime.call_user_function_values(comparator, [left, right], undefined_value(),
			false)!
		return result.number > 0
	}
	left_nan := is_nan_number(left.number)
	right_nan := is_nan_number(right.number)
	if left_nan || right_nan {
		return left_nan && !right_nan
	}
	return left.number > right.number
}
