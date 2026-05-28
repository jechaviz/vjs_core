module veloscript_core

fn (mut runtime Runtime) array_callback(args []Expr) !Value {
	if args.len == 0 {
		return runtime.throw_type_error('array callback required')
	}
	callback := runtime.eval_expr(args[0])!
	if !is_callable(callback) {
		return runtime.throw_type_error('array callback must be a function')
	}
	return callback
}

fn (mut runtime Runtime) sort_array_items(mut items []Value, comparator Value) ! {
	for index in 1 .. items.len {
		current := items[index]
		mut cursor := index - 1
		for cursor >= 0 {
			comparison := runtime.array_sort_compare_values(items[cursor], current, comparator)!
			if runtime.throwing {
				return
			}
			if comparison <= 0 {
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

fn (mut runtime Runtime) array_sort_values(receiver Value, values []Value) !Value {
	return runtime.array_sort_values_with_ref(receiver, values, '')
}

fn (mut runtime Runtime) array_sort_values_with_ref(receiver Value, values []Value, receiver_ref string) !Value {
	if receiver.is_nullish() {
		runtime.clear_array_sort_nested_this_update()
		return runtime.throw_type_error('Array.prototype.sort receiver is not object coercible')
	}
	object_receiver := object_constructor_value(receiver)
	comparator := runtime.array_sort_comparator(values)!
	if runtime.throwing {
		runtime.clear_array_sort_nested_this_update()
		return undefined_value()
	}
	live_ref := if receiver_ref != '' {
		receiver_ref
	} else {
		runtime.array_callback_receiver_ref(object_receiver)
	}
	mut current_receiver := runtime.array_callback_live_receiver(object_receiver, live_ref)
	length_number := runtime.array_like_length_number_value(current_receiver)!
	if runtime.throwing {
		runtime.clear_array_sort_nested_this_update()
		return undefined_value()
	}
	if length_number > f64(runtime.policy.max_array_items) {
		return runtime.throw_js_error('RangeError', 'Array.prototype.sort length too large')
	}
	length := int(length_number)
	mut items := []Value{cap: length}
	for index in 0 .. length {
		current_receiver = runtime.array_callback_live_receiver(object_receiver, live_ref)
		key := index.str()
		exists := if current_receiver.kind == .proxy {
			runtime.proxy_has(current_receiver, key)!
		} else {
			runtime.array_like_has_property(current_receiver, key)
		}
		if runtime.throwing {
			return undefined_value()
		}
		if exists {
			items << runtime.array_like_index_value(current_receiver, index)!
			if runtime.throwing {
				return undefined_value()
			}
		}
	}
	runtime.sort_array_items(mut items, comparator)!
	if runtime.throwing {
		runtime.clear_array_sort_nested_this_update()
		return undefined_value()
	}
	current_receiver = runtime.array_callback_live_receiver(object_receiver, live_ref)
	for index, item in items {
		current_receiver = runtime.array_sort_set_property(current_receiver, index.str(), item,
			live_ref)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	for index in items.len .. length {
		current_receiver = runtime.array_sort_delete_property(current_receiver, index.str(),
			live_ref)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	runtime.mark_array_sort_receiver_updated(current_receiver)
	return current_receiver
}

fn (mut runtime Runtime) array_sort_comparator(values []Value) !Value {
	if values.len == 0 || values[0].kind == .undefined {
		return undefined_value()
	}
	if !is_callable(values[0]) {
		return runtime.throw_type_error('Array.prototype.sort comparator must be callable')
	}
	return values[0]
}

fn (mut runtime Runtime) array_sort_compare_values(left Value, right Value, comparator Value) !f64 {
	if left.kind == .undefined && right.kind == .undefined {
		return 0.0
	}
	if left.kind == .undefined {
		return 1.0
	}
	if right.kind == .undefined {
		return -1.0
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
	left_key := runtime.array_sort_default_key_value(left)!
	if runtime.throwing {
		return 0.0
	}
	right_key := runtime.array_sort_default_key_value(right)!
	if runtime.throwing {
		return 0.0
	}
	if array_sort_default_key_less(left_key, right_key) {
		return -1.0
	}
	if array_sort_default_key_less(right_key, left_key) {
		return 1.0
	}
	return 0.0
}

fn (mut runtime Runtime) array_sort_default_key_value(value Value) !string {
	if value.kind == .array {
		return array_join_text(value.items, ',')
	}
	return runtime.to_js_string_value(value)
}

fn array_sort_default_key_less(left string, right string) bool {
	left_units := utf16_code_units(left)
	right_units := utf16_code_units(right)
	limit := min_int(left_units.len, right_units.len)
	for index in 0 .. limit {
		if left_units[index] < right_units[index] {
			return true
		}
		if left_units[index] > right_units[index] {
			return false
		}
	}
	return left_units.len < right_units.len
}

fn (mut runtime Runtime) array_sort_set_property(receiver Value, key string, value Value, receiver_ref string) !Value {
	if is_typed_array_value(receiver) && is_array_index_property_key(key) {
		updated := runtime.typed_array_set_current_index(receiver, int(key.i64()), value)!
		if runtime.throwing {
			return receiver
		}
		return runtime.array_sort_commit_receiver(receiver_ref, updated)
	}
	result := runtime.array_mutation_set_property(receiver, key, value, receiver_ref, 'sort')!
	if runtime.throwing {
		return receiver
	}
	updated := if result.via_setter {
		runtime.array_callback_live_receiver(result.value, receiver_ref)
	} else {
		result.value
	}
	return runtime.array_sort_commit_receiver(receiver_ref, updated)
}

fn (mut runtime Runtime) array_sort_delete_property(receiver Value, key string, receiver_ref string) !Value {
	updated := runtime.array_mutation_delete_property(receiver, key)!
	if runtime.throwing {
		return receiver
	}
	return runtime.array_sort_commit_receiver(receiver_ref, updated)
}

fn (mut runtime Runtime) array_sort_commit_receiver(receiver_ref string, updated Value) Value {
	runtime.mark_array_sort_receiver_updated(updated)
	if receiver_ref == '' {
		return updated
	}
	runtime.assign_name(receiver_ref, updated)
	return runtime.lookup(receiver_ref) or { updated }
}

fn (mut runtime Runtime) clear_array_sort_nested_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}

fn (mut runtime Runtime) mark_array_sort_receiver_updated(updated Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
}

fn relative_index(index int, length int) int {
	if index < 0 {
		return length + index
	}
	return index
}

fn (mut runtime Runtime) array_to_spliced(base Value, args []Expr) !Value {
	mut start := 0
	if args.len > 0 {
		start = int(runtime.eval_expr(args[0])!.number)
	}
	actual_start := clamp_index(start, base.items.len)
	mut delete_count := base.items.len - actual_start
	if args.len > 1 {
		delete_count = clamp_delete_count(int(runtime.eval_expr(args[1])!.number),
			base.items.len - actual_start)
	}
	mut items := []Value{cap: base.items.len - delete_count + max_int(args.len - 2, 0)}
	items << base.items[..actual_start]
	if args.len > 2 {
		items << runtime.eval_argument_values(args[2..])!
	}
	tail := actual_start + delete_count
	if tail < base.items.len {
		items << base.items[tail..]
	}
	return array_value(items)
}

fn clamp_delete_count(value int, available int) int {
	if value < 0 {
		return 0
	}
	if value > available {
		return available
	}
	return value
}

fn max_int(left int, right int) int {
	if left > right {
		return left
	}
	return right
}
