module veloscript_core

fn (mut runtime Runtime) typed_array_includes(target Expr, base Value, args []Expr) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.includes')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	values := runtime.eval_argument_values(args)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_includes_search(target, base, values, length)
}

fn (mut runtime Runtime) typed_array_includes_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.includes')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	return runtime.typed_array_includes_search_values(base, values, length)
}

fn (mut runtime Runtime) typed_array_includes_search(target Expr, base Value, values []Value, length int) !Value {
	needle, start := runtime.typed_array_includes_args(values, length)!
	if runtime.throwing {
		return undefined_value()
	}
	live_base := runtime.typed_array_live_receiver(target, base)
	return runtime.typed_array_includes_scan(live_base, needle, start, length)
}

fn (mut runtime Runtime) typed_array_includes_search_values(base Value, values []Value, length int) !Value {
	needle, start := runtime.typed_array_includes_args(values, length)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_includes_scan(base, needle, start, length)
}

fn (mut runtime Runtime) typed_array_includes_args(values []Value, length int) !(Value, int) {
	if length <= 0 {
		return undefined_value(), length
	}
	needle := if values.len > 0 { values[0] } else { undefined_value() }
	from_number := if values.len > 1 { runtime.to_number_value(values[1])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value(), length
	}
	return needle, array_includes_start_index(from_number, length)
}

fn (mut runtime Runtime) typed_array_includes_scan(base Value, needle Value, start int, length int) !Value {
	if length <= 0 {
		return bool_value(false)
	}
	for index in start .. length {
		item := runtime.typed_array_includes_index_value(base, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if array_search_same_value_zero(item, needle) {
			return bool_value(true)
		}
	}
	return bool_value(false)
}

fn (mut runtime Runtime) typed_array_includes_index_value(base Value, index int) !Value {
	if buffer := runtime.typed_array_backing_buffer(base) {
		if runtime.array_buffer_is_detached(buffer) {
			return undefined_value()
		}
	}
	return runtime.typed_array_current_index_value(base, index)
}
