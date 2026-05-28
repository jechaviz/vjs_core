module veloscript_core

fn array_search_same_value_zero(left Value, right Value) bool {
	if left.kind == .number && right.kind == .number && is_nan_number(left.number)
		&& is_nan_number(right.number) {
		return true
	}
	return array_search_strict_equal(left, right)
}

fn array_search_strict_equal(left Value, right Value) bool {
	if left.kind != right.kind {
		return false
	}
	if left.kind == .array {
		if is_typed_array_value(left) && is_typed_array_value(right)
			&& typed_array_identity_match(left, right) {
			return true
		}
		return array_identity_match(left, right)
	}
	if left.kind == .object {
		return same_object_identity(left, right)
	}
	if left.kind == .func {
		if same_function_identity(left, right) {
			return true
		}
		return function_identity(left) == none && function_identity(right) == none
			&& strict_equal(left, right)
	}
	return strict_equal(left, right)
}
