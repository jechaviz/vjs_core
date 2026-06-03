module veloscript_core

fn same_value(left Value, right Value) bool {
	if left.kind != right.kind {
		return false
	}
	if is_array_buffer_value(left) || is_array_buffer_value(right) {
		return same_value_array_buffer(left, right)
	}
	return match left.kind {
		.number { same_value_number(left.number, right.number) }
		.array { same_value_array(left, right) }
		.object { same_value_object(left, right) }
		.date, .regexp, .proxy { same_value_object(left, right) }
		.func { same_value_function(left, right) }
		.set, .map { same_collection_identity(left, right) }
		else { strict_equal(left, right) }
	}
}

fn same_value_array_buffer(left Value, right Value) bool {
	if same_array_buffer_identity(left, right) {
		return true
	}
	return array_buffer_identity(left) == none && array_buffer_identity(right) == none
		&& same_value_object(left, right)
}

fn same_value_number(left f64, right f64) bool {
	if is_nan_number(left) || is_nan_number(right) {
		return is_nan_number(left) && is_nan_number(right)
	}
	if left == 0 && right == 0 {
		return is_negative_zero_number(left) == is_negative_zero_number(right)
	}
	return left == right
}

fn same_value_array(left Value, right Value) bool {
	if is_typed_array_value(left) && is_typed_array_value(right)
		&& typed_array_identity_match(left, right) {
		return true
	}
	return array_identity_match(left, right)
}

fn same_value_object(left Value, right Value) bool {
	if same_object_identity(left, right) {
		return true
	}
	if object_identity(left) != none || object_identity(right) != none {
		return false
	}
	return strict_equal(left, right)
}

fn same_value_function(left Value, right Value) bool {
	if same_function_identity(left, right) {
		return true
	}
	if function_identity(left) != none || function_identity(right) != none {
		return false
	}
	return strict_equal(left, right)
}

fn array_identity_match(left Value, right Value) bool {
	if same_array_identity(left, right) {
		return true
	}
	left_marker := left.hidden[array_prototype_identity_key] or { undefined_value() }
	right_marker := right.hidden[array_prototype_identity_key] or { undefined_value() }
	if left_marker.kind == .str && right_marker.kind == .str
		&& left_marker.text == right_marker.text {
		return true
	}
	return left.items.len > 0 && right.items.len > 0 && left.items.len == right.items.len
		&& left.items.data == right.items.data
		&& array_logical_length(left) == array_logical_length(right)
}

fn typed_array_identity_match(left Value, right Value) bool {
	if left.text != right.text || array_logical_length(left) != array_logical_length(right) {
		return false
	}
	left_buffer := object_property_lookup(left, typed_array_buffer_value_key)
	right_buffer := object_property_lookup(right, typed_array_buffer_value_key)
	if is_array_buffer_value(left_buffer) && is_array_buffer_value(right_buffer)
		&& same_array_buffer_identity(left_buffer, right_buffer)
		&& typed_array_byte_offset_value(left) == typed_array_byte_offset_value(right) {
		return true
	}
	return left.items.len > 0 && right.items.len > 0 && left.items.data == right.items.data
}
