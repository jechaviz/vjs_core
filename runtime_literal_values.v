module veloscript_core

fn literal_value(value string) Value {
	if value.starts_with('__str__:') {
		return string_value(value.all_after('__str__:'))
	}
	if value.ends_with('n') && value.len > 1 {
		clean := numeric_literal_without_separators_until(value, value.len - 1)
		normalized := bigint_literal_text(clean) or { clean }
		return bigint_value(normalized)
	}
	if value.len > 0 && value[0].is_digit() {
		return number_value(number_literal_value(value))
	}
	return string_value(value)
}

fn number_literal_value(value string) f64 {
	clean := numeric_literal_without_separators(value)
	if prefixed := number_from_prefixed_text(clean) {
		return prefixed
	}
	return clean.f64()
}
