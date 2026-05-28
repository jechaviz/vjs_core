module veloscript_core

fn (mut runtime Runtime) array_copy_by_change_result(length f64, method string) !Value {
	if length > js_max_array_length {
		return runtime.throw_js_error('RangeError', '${method} result length exceeds array limit')
	}
	if length > f64(runtime.policy.max_array_items) {
		return runtime.throw_js_error('RangeError', '${method} result length exceeds runtime limit')
	}
	return array_value_preserve_metadata_with_length_number(runtime.array_value([]), [], length)
}

fn (mut runtime Runtime) array_copy_by_change_get(receiver Value, index f64) !Value {
	return runtime.array_like_index_number_value(receiver, index)
}

fn (mut runtime Runtime) array_copy_by_change_set(result Value, index f64, value Value) !Value {
	return runtime.array_create_data_property_or_throw(result, trim_number(index), value)
}

fn array_with_actual_index(relative_index f64, length f64) f64 {
	if relative_index < 0.0 {
		return length + relative_index
	}
	return relative_index
}
