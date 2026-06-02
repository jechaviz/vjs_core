module veloscript_core

fn (mut runtime Runtime) string_split(base Value, args []Expr) !Value {
	return runtime.string_split_values(base, runtime.eval_argument_values(args)!)!
}

fn (mut runtime Runtime) string_split_values(base Value, values []Value) !Value {
	if values.len == 0 {
		return array_value([string_value(base.text)])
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
		return array_value([])
	}
	if separator.kind == .undefined {
		return array_value([string_value(base.text)])
	}
	separator_text := runtime.to_js_string_value(separator)!
	if runtime.throwing {
		return undefined_value()
	}
	return array_value(split_string_parts(base.text, separator_text, limit).map(string_value(it)))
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
	mut parts := []string{}
	mut offset := 0
	for {
		index := text[offset..].index(separator) or {
			parts << text[offset..]
			return parts
		}
		absolute := offset + index
		parts << text[offset..absolute]
		if split_limit_reached(parts.len, limit) {
			return parts
		}
		offset = absolute + separator.len
	}
	return parts
}

fn split_string_chars(text string, limit int) []string {
	mut parts := []string{cap: text.len}
	for index in 0 .. text.len {
		parts << text[index].ascii_str()
		if split_limit_reached(parts.len, limit) {
			return parts
		}
	}
	return parts
}

fn split_limit_reached(length int, limit int) bool {
	return limit >= 0 && length >= limit
}
