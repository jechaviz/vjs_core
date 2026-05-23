module veloscript_core

fn (mut runtime Runtime) array_map(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	if runtime.throwing {
		return undefined_value()
	}
	array_arg := array_value(base.items)
	mut mapped := []Value{cap: base.items.len}
	for index, item in base.items {
		mapped << runtime.call_array_callback(callback, this_arg, item, index, array_arg)!
	}
	return array_value(mapped)
}

fn (mut runtime Runtime) array_flat_map(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	if runtime.throwing {
		return undefined_value()
	}
	array_arg := array_value(base.items)
	mut mapped := []Value{}
	for index, item in base.items {
		value := runtime.call_array_callback(callback, this_arg, item, index, array_arg)!
		if value.kind == .array {
			mapped << value.items
		} else {
			mapped << value
		}
	}
	return array_value(mapped)
}

fn (mut runtime Runtime) array_filter(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	if runtime.throwing {
		return undefined_value()
	}
	array_arg := array_value(base.items)
	mut filtered := []Value{}
	for index, item in base.items {
		if runtime.call_array_callback(callback, this_arg, item, index, array_arg)!.truthy() {
			filtered << item
		}
	}
	return array_value(filtered)
}

fn (mut runtime Runtime) array_for_each(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	if runtime.throwing {
		return undefined_value()
	}
	array_arg := array_value(base.items)
	for index, item in base.items {
		runtime.call_array_callback(callback, this_arg, item, index, array_arg)!
	}
	return undefined_value()
}

fn (mut runtime Runtime) array_some(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	if runtime.throwing {
		return undefined_value()
	}
	array_arg := array_value(base.items)
	for index, item in base.items {
		if runtime.call_array_callback(callback, this_arg, item, index, array_arg)!.truthy() {
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn (mut runtime Runtime) array_every(base Value, args []Expr) !Value {
	return runtime.array_every_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) array_every_values(receiver Value, values []Value) !Value {
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.array_like_length_value(receiver)!
	for index in 0 .. length {
		if !has_property(receiver, index.str()) {
			continue
		}
		item := runtime.array_like_index_value(receiver, index)!
		if !runtime.call_array_callback(callback, this_arg, item, index, receiver)!.truthy() {
			return bool_value(false)
		}
	}
	return bool_value(true)
}

fn (mut runtime Runtime) array_find(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	if runtime.throwing {
		return undefined_value()
	}
	array_arg := array_value(base.items)
	for index, item in base.items {
		if runtime.call_array_callback(callback, this_arg, item, index, array_arg)!.truthy() {
			return item
		}
	}
	return undefined_value()
}

fn (mut runtime Runtime) array_find_index(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	if runtime.throwing {
		return undefined_value()
	}
	array_arg := array_value(base.items)
	for index, item in base.items {
		if runtime.call_array_callback(callback, this_arg, item, index, array_arg)!.truthy() {
			return number_value(index)
		}
	}
	return number_value(-1)
}

fn (mut runtime Runtime) array_find_last(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	if runtime.throwing {
		return undefined_value()
	}
	array_arg := array_value(base.items)
	for offset := base.items.len - 1; offset >= 0; offset-- {
		if runtime.call_array_callback(callback, this_arg, base.items[offset], offset, array_arg)!.truthy() {
			return base.items[offset]
		}
		if offset == 0 {
			break
		}
	}
	return undefined_value()
}

fn (mut runtime Runtime) array_find_last_index(base Value, args []Expr) !Value {
	callback, this_arg := runtime.array_callback_context(args)!
	if runtime.throwing {
		return undefined_value()
	}
	array_arg := array_value(base.items)
	for offset := base.items.len - 1; offset >= 0; offset-- {
		if runtime.call_array_callback(callback, this_arg, base.items[offset], offset, array_arg)!.truthy() {
			return number_value(offset)
		}
		if offset == 0 {
			break
		}
	}
	return number_value(-1)
}

fn (mut runtime Runtime) array_callback_context(args []Expr) !(Value, Value) {
	callback := runtime.array_callback(args)!
	this_arg := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
	return callback, this_arg
}

fn (mut runtime Runtime) array_callback_context_values(values []Value) !(Value, Value) {
	if values.len == 0 || !is_callable(values[0]) {
		return runtime.throw_type_error('array callback must be a function'), undefined_value()
	}
	this_arg := if values.len > 1 { values[1] } else { undefined_value() }
	return values[0], this_arg
}

fn (mut runtime Runtime) call_array_callback(callback Value, this_arg Value, item Value, index int, array_arg Value) !Value {
	return runtime.call_callable_value(callback, [
		item,
		number_value(index),
		array_arg,
	], this_arg)
}

fn (mut runtime Runtime) call_array_reduce_callback(callback Value, acc Value, item Value, index int, array_arg Value) !Value {
	return runtime.call_callable_value(callback, [
		acc,
		item,
		number_value(index),
		array_arg,
	], undefined_value())
}
