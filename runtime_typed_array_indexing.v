module veloscript_core

fn (mut runtime Runtime) typed_array_at(base Value, args []Expr) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.at')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	index_value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_at_index_value(base, length, index_value)
}

fn (mut runtime Runtime) typed_array_at_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.at')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	index_value := if values.len > 0 { values[0] } else { undefined_value() }
	return runtime.typed_array_at_index_value(base, length, index_value)
}

fn (mut runtime Runtime) typed_array_at_index_value(base Value, length int, index_value Value) !Value {
	requested_index := runtime.array_splice_to_integer(index_value)!
	if runtime.throwing {
		return undefined_value()
	}
	actual_index := array_with_actual_index(requested_index, f64(length))
	if actual_index < 0.0 || actual_index >= f64(length) {
		return undefined_value()
	}
	return runtime.typed_array_current_index_value(base, int(actual_index))
}
