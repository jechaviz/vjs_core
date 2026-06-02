module veloscript_core

fn (mut runtime Runtime) string_split(base Value, args []Expr) !Value {
	return runtime.string_split_values(base, runtime.eval_argument_values(args)!)!
}

fn (mut runtime Runtime) string_split_values(base Value, values []Value) !Value {
	if values.len == 0 {
		return array_value_owned([string_value(base.text)])
	}
	separator := values[0]
	limit_value := if values.len > 1 { values[1] } else { undefined_value() }
	custom := runtime.call_string_symbol_method(separator, symbol_split_value(), [
		base,
		limit_value,
	])!
	if custom.handled {
		return custom.value
	}
	limit := runtime.split_limit(limit_value)!
	if runtime.throwing {
		return undefined_value()
	}
	if limit == 0 {
		return array_value_owned([])
	}
	if separator.kind == .undefined {
		return array_value_owned([string_value(base.text)])
	}
	separator_text := runtime.to_js_string_value(separator)!
	if runtime.throwing {
		return undefined_value()
	}
	return array_value_owned(split_string_values(base.text, separator_text, limit))
}

fn (mut runtime Runtime) split_limit(value Value) !int {
	if value.kind == .undefined {
		return -1
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0
	}
	return int(to_uint32_value(number_value(number)))
}

fn split_string_parts(text string, separator string, limit int) []string {
	if limit == 0 {
		return []
	}
	if separator == '' {
		return split_string_chars(text, limit)
	}
	mut parts := []string{cap: split_result_capacity(text.len, separator.len, limit)}
	mut offset := 0
	for offset <= text.len {
		index := text.index_after(separator, offset) or {
			parts << text[offset..]
			return parts
		}
		parts << text[offset..index]
		if split_limit_reached(parts.len, limit) {
			return parts
		}
		offset = index + separator.len
	}
	return parts
}

fn split_string_chars(text string, limit int) []string {
	mut parts := []string{cap: split_result_capacity(text.len, 0, limit)}
	for index in 0 .. text.len {
		parts << text[index].ascii_str()
		if split_limit_reached(parts.len, limit) {
			return parts
		}
	}
	return parts
}

fn split_string_values(text string, separator string, limit int) []Value {
	if limit == 0 {
		return []
	}
	if separator == '' {
		return split_string_char_values(text, limit)
	}
	mut values := []Value{cap: split_result_capacity(text.len, separator.len, limit)}
	mut offset := 0
	for offset <= text.len {
		index := text.index_after(separator, offset) or {
			values << string_value(text[offset..])
			return values
		}
		values << string_value(text[offset..index])
		if split_limit_reached(values.len, limit) {
			return values
		}
		offset = index + separator.len
	}
	return values
}

fn split_string_char_values(text string, limit int) []Value {
	mut values := []Value{cap: split_result_capacity(text.len, 0, limit)}
	for index in 0 .. text.len {
		values << string_value(text[index].ascii_str())
		if split_limit_reached(values.len, limit) {
			return values
		}
	}
	return values
}

fn split_result_capacity(text_len int, separator_len int, limit int) int {
	mut max_parts := if separator_len == 0 { text_len } else { text_len + 1 }
	if separator_len > 0 && max_parts == 0 {
		max_parts = 1
	}
	if limit >= 0 && limit < max_parts {
		max_parts = limit
	}
	if max_parts > 32 {
		return 32
	}
	return max_parts
}

fn split_limit_reached(length int, limit int) bool {
	return limit >= 0 && length >= limit
}
