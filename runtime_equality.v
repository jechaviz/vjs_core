module veloscript_core

fn strict_equal(left Value, right Value) bool {
	if left.kind != right.kind {
		return false
	}
	if left.kind == .number {
		return left.number == right.number
	}
	if left.kind == .promise || left.kind == .native_func {
		return left.text == right.text && left.number == right.number
	}
	if left.kind == .func {
		if same_function_identity(left, right) {
			return true
		}
		return function_identity(left) == none && function_identity(right) == none
			&& left.display() == right.display()
	}
	if left.kind in [.set, .map] {
		return same_collection_identity(left, right)
	}
	if is_array_buffer_value(left) || is_array_buffer_value(right) {
		if same_array_buffer_identity(left, right) {
			return true
		}
		if array_buffer_identity(left) != none || array_buffer_identity(right) != none {
			return false
		}
	}
	if left.kind in [.object, .array] {
		if same_value_identity(left, right) {
			return true
		}
		if value_identity(left) != none || value_identity(right) != none {
			return false
		}
	}
	return left.display() == right.display()
}

fn loose_equal(left Value, right Value) bool {
	if strict_equal(left, right) {
		return true
	}
	if (has_is_html_dda_slot(left) && right.is_nullish())
		|| (left.is_nullish() && has_is_html_dda_slot(right)) {
		return true
	}
	if (left.kind == .undefined && right.kind == .null)
		|| (left.kind == .null && right.kind == .undefined) {
		return true
	}
	if left.kind == .bigint && right.kind == .number {
		return loose_equal_bigint_number(left, right)
	}
	if left.kind == .number && right.kind == .bigint {
		return loose_equal_bigint_number(right, left)
	}
	if left.kind == .number && right.kind == .str {
		return left.number == right.text.f64()
	}
	if left.kind == .str && right.kind == .number {
		return left.text.f64() == right.number
	}
	return false
}

fn loose_equal_bigint_number(bigint Value, number Value) bool {
	if !is_integer_number(number.number) {
		return false
	}
	bigint_int := to_bigint_i64(bigint) or { return false }
	return f64(bigint_int) == number.number
}
