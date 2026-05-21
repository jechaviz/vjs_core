module veloscript_core

fn (mut runtime Runtime) array_reduce_right(base Value, args []Expr) !Value {
	callback := runtime.array_callback(args)!
	if base.items.len == 0 && args.len < 2 {
		return error('reduceRight of empty array with no initial value')
	}
	array_arg := array_value(base.items)
	mut index := base.items.len - 1
	mut acc := if args.len > 1 {
		runtime.eval_expr(args[1])!
	} else {
		value := base.items[index]
		if index == 0 {
			return value
		}
		index--
		value
	}
	for {
		acc = runtime.call_user_function_values(callback, [
			acc,
			base.items[index],
			number_value(index),
			array_arg,
		], undefined_value(), false)!
		if index == 0 {
			break
		}
		index--
	}
	return acc
}

fn (mut runtime Runtime) array_last_index_of(base Value, args []Expr) !Value {
	needle := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	mut index := base.items.len - 1
	if args.len > 1 {
		from := int(runtime.eval_expr(args[1])!.number)
		index = if from < 0 { base.items.len + from } else { min_int(from, base.items.len - 1) }
	}
	for index >= 0 {
		if strict_equal(base.items[index], needle) {
			return number_value(index)
		}
		if index == 0 {
			break
		}
		index--
	}
	return number_value(-1)
}

fn (mut runtime Runtime) array_copy_within(target Expr, base Value, args []Expr) !Value {
	receiver := array_receiver_name(target, 'copyWithin')!
	length := base.items.len
	to := if args.len > 0 { clamp_index(int(runtime.eval_expr(args[0])!.number), length) } else { 0 }
	from := if args.len > 1 {
		clamp_index(int(runtime.eval_expr(args[1])!.number), length)
	} else {
		0
	}
	final := if args.len > 2 {
		clamp_index(int(runtime.eval_expr(args[2])!.number), length)
	} else {
		length
	}
	count := min_int(final - from, length - to)
	mut items := base.items.clone()
	if count > 0 {
		snapshot := items[from..from + count].clone()
		for offset, item in snapshot {
			items[to + offset] = item
		}
	}
	result := array_value(items)
	runtime.assign_name(receiver, result)
	return result
}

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
