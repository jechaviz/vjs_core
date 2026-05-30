module veloscript_core

fn (mut runtime Runtime) typed_array_join(target Expr, base Value, args []Expr) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.join')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	values := runtime.eval_argument_values(args)!
	if runtime.throwing {
		return undefined_value()
	}
	separator := runtime.typed_array_join_separator(values)!
	if runtime.throwing {
		return undefined_value()
	}
	live_base := runtime.typed_array_live_receiver(target, base)
	return runtime.typed_array_join_text(live_base, length, separator)
}

fn (mut runtime Runtime) typed_array_join_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.join')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	separator := runtime.typed_array_join_separator(values)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_join_text(base, length, separator)
}

fn (mut runtime Runtime) typed_array_join_separator(values []Value) !string {
	if values.len == 0 {
		return ','
	}
	return runtime.array_join_separator_value(values[0])
}

fn (mut runtime Runtime) typed_array_join_text(base Value, length int, separator string) !Value {
	runtime.guard_array_items(length, 'TypedArray.prototype.join')!
	if length <= 0 {
		return string_value('')
	}
	mut out := ''
	for index in 0 .. length {
		if index > 0 {
			runtime.guard_string_bytes(out.len + separator.len, 'TypedArray.prototype.join')!
			out += separator
		}
		item := runtime.typed_array_join_index_value(base, index)!
		if runtime.throwing {
			return undefined_value()
		}
		part := runtime.array_join_item_value(item)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.guard_string_bytes(out.len + part.len, 'TypedArray.prototype.join')!
		out += part
	}
	return string_value(out)
}

fn (mut runtime Runtime) typed_array_join_index_value(base Value, index int) !Value {
	if buffer := runtime.typed_array_backing_buffer(base) {
		if runtime.array_buffer_is_detached(buffer) {
			return undefined_value()
		}
	}
	return runtime.typed_array_current_index_value(base, index)
}

fn (mut runtime Runtime) typed_array_to_locale_string(base Value) !Value {
	return runtime.typed_array_to_locale_string_values(base)
}

fn (mut runtime Runtime) typed_array_to_locale_string_values(base Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.toLocaleString')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.array_to_locale_string_values(base)
}
