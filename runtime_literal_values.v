module veloscript_core

fn literal_value(value string) Value {
	if value == 'true' {
		return bool_value(true)
	}
	if value == 'false' {
		return bool_value(false)
	}
	if value == 'null' {
		return null_value()
	}
	if value.starts_with('__str__:') {
		return string_value(value.all_after('__str__:'))
	}
	if value.ends_with('n') && value.len > 1 {
		clean := numeric_literal_without_separators_until(value, value.len - 1)
		normalized := bigint_literal_text(clean) or { clean }
		return bigint_value(normalized)
	}
	if value_is_number_literal_text(value) {
		return number_value(number_literal_value(value))
	}
	return string_value(value)
}

fn value_is_number_literal_text(value string) bool {
	return value.len > 0
		&& (value[0].is_digit() || (value.len > 1 && value[0] == `.` && value[1].is_digit()))
}

fn number_literal_value(value string) f64 {
	clean := numeric_literal_without_separators(value)
	if prefixed := number_from_prefixed_text(clean) {
		return prefixed
	}
	return clean.f64()
}
