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
			if !runtime.array_sort_should_swap(items[cursor], current, comparator)! {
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

fn (mut runtime Runtime) array_sort_should_swap(left Value, right Value, comparator Value) !bool {
	if comparator.kind == .func {
		result := runtime.call_user_function_values(comparator, [left, right], undefined_value(),
			false)!
		return result.number > 0
	}
	if left.kind == .undefined && right.kind == .undefined {
		return false
	}
	if left.kind == .undefined {
		return true
	}
	if right.kind == .undefined {
		return false
	}
	return array_sort_default_key(left) > array_sort_default_key(right)
}

fn array_sort_default_key(value Value) string {
	if value.kind == .array {
		return array_join_text(value.items, ',')
	}
	return to_js_string(value)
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
