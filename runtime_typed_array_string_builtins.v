module veloscript_core

import strings

const typed_array_join_builder_max_capacity = 1048576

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
	mut out := strings.new_builder(typed_array_join_builder_capacity(length, separator.len,
		runtime.active_string_budget_limit()))
	mut total_len := 0
	for index in 0 .. length {
		if index > 0 {
			total_len = runtime.guard_string_append_bytes(total_len, separator.len,
				'TypedArray.prototype.join')!
			out.write_string(separator)
		}
		item := runtime.typed_array_join_index_value(base, index)!
		if runtime.throwing {
			return undefined_value()
		}
		part := runtime.array_join_item_value(item)!
		if runtime.throwing {
			return undefined_value()
		}
		total_len = runtime.guard_string_append_bytes(total_len, part.len,
			'TypedArray.prototype.join')!
		out.write_string(part)
	}
	return string_value(out.str())
}

fn typed_array_join_builder_capacity(length int, separator_len int, budget int) int {
	if length <= 0 {
		return 0
	}
	mut unit := separator_len + 4
	if unit < 8 {
		unit = 8
	}
	mut cap := typed_array_join_saturating_product(length, unit,
		typed_array_join_builder_max_capacity)
	if budget > 0 {
		cap = min_int(cap, min_int(budget, typed_array_join_builder_max_capacity))
	}
	return cap
}

fn typed_array_join_saturating_product(left int, right int, cap int) int {
	if left <= 0 || right <= 0 {
		return 0
	}
	if cap > 0 && left > cap / right {
		return cap
	}
	return left * right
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
