module veloscript_core

fn (mut runtime Runtime) data_view_offset_index(args []Expr, index int) !int {
	if args.len <= index {
		return 0
	}
	value := runtime.eval_expr(args[index])!
	if runtime.throwing {
		return 0
	}
	return runtime.to_index_value(value, 'DataView offset')!
}

fn (mut runtime Runtime) data_view_offset_index_value(values []Value, index int) !int {
	if values.len <= index || values[index].kind == .undefined {
		return 0
	}
	return runtime.to_index_value(values[index], 'DataView offset')!
}

fn (mut runtime Runtime) data_view_require_attached(base Value) bool {
	if runtime.array_buffer_is_detached(data_view_buffer(base)) {
		runtime.throw_type_error('ArrayBuffer is detached')
		return false
	}
	return true
}

fn (mut runtime Runtime) data_view_require_mutable(base Value) bool {
	if array_buffer_immutable(data_view_buffer(base)) {
		runtime.throw_type_error('ArrayBuffer is immutable')
		return false
	}
	return true
}

fn (mut runtime Runtime) data_view_require_js_range(length int, offset int, byte_count int) bool {
	if offset < 0 || offset + byte_count > length {
		runtime.throw_js_error('RangeError', 'DataView offset out of range')
		return false
	}
	return true
}

fn (mut runtime Runtime) data_view_validate_constructed_view(base Value) bool {
	buffer := data_view_buffer(base)
	if runtime.array_buffer_is_detached(buffer) {
		runtime.throw_type_error('ArrayBuffer is detached')
		return false
	}
	current := runtime.current_array_buffer_value(buffer)
	offset := data_view_byte_offset(base)
	if offset > current.items.len {
		runtime.throw_js_error('RangeError', 'DataView offset out of range')
		return false
	}
	if !data_view_auto_length(base) && offset + base.items.len > current.items.len {
		runtime.throw_js_error('RangeError', 'DataView offset out of range')
		return false
	}
	return true
}

fn data_view_value_arg_value(values []Value, index int) Value {
	if values.len <= index {
		return undefined_value()
	}
	return values[index]
}
