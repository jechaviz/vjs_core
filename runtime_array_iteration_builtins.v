module veloscript_core

import math

fn (mut runtime Runtime) array_includes(base Value, args []Expr) !Value {
	needle := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	start := if args.len > 1 {
		array_includes_start_index(to_number(runtime.eval_expr(args[1])!), base.items.len)
	} else {
		0
	}
	for index in start .. base.items.len {
		if same_value_zero(base.items[index], needle) {
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn array_includes_start_index(from_number f64, length int) int {
	if is_nan_number(from_number) || from_number == 0 {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return 0
		}
		return length
	}
	truncated := math.trunc(from_number)
	if truncated >= f64(length) {
		return length
	}
	if truncated <= -f64(length) {
		return 0
	}
	if truncated < 0 {
		start := length + int(truncated)
		if start < 0 {
			return 0
		}
		return start
	}
	return int(truncated)
}

fn (mut runtime Runtime) array_index_of(base Value, args []Expr) !Value {
	needle := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	start := if args.len > 1 {
		array_forward_start_index(to_number(runtime.eval_expr(args[1])!), base.items.len)
	} else {
		0
	}
	for index in start .. base.items.len {
		if strict_equal(base.items[index], needle) {
			return number_value(index)
		}
	}
	return number_value(-1)
}

fn array_forward_start_index(from_number f64, length int) int {
	if is_nan_number(from_number) || from_number == 0 {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return 0
		}
		return length
	}
	return clamp_forward_start(int(math.trunc(from_number)), length)
}

fn clamp_forward_start(index int, length int) int {
	if index >= length {
		return length
	}
	if index < 0 {
		start := length + index
		if start < 0 {
			return 0
		}
		return start
	}
	return index
}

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
	mut index := if args.len > 1 {
		array_backward_start_index(to_number(runtime.eval_expr(args[1])!), base.items.len)
	} else {
		base.items.len - 1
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

fn array_backward_start_index(from_number f64, length int) int {
	if length == 0 {
		return -1
	}
	if is_nan_number(from_number) {
		return 0
	}
	if !is_finite_number(from_number) {
		if from_number < 0 {
			return -1
		}
		return length - 1
	}
	truncated := int(math.trunc(from_number))
	if truncated >= length {
		return length - 1
	}
	if truncated < 0 {
		return length + truncated
	}
	return truncated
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
