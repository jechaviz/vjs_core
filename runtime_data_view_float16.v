module veloscript_core

fn (mut runtime Runtime) data_view_get_float16_value(receiver Value, values []Value) !Value {
	offset := runtime.data_view_offset_index_value(values, 0)!
	if runtime.throwing {
		return undefined_value()
	}
	if !runtime.data_view_require_attached(receiver) {
		return undefined_value()
	}
	if !runtime.data_view_require_js_range(receiver.items.len, offset, 2) {
		return undefined_value()
	}
	little := data_view_little_endian_value(values, 1)
	return number_value(f16_value_from_bits(u16(runtime.data_view_read_u16(receiver, offset, little)!)))
}

fn (mut runtime Runtime) data_view_get_float16_member(base Value, args []Expr) !Value {
	offset := runtime.data_view_offset_index(args, 0)!
	if runtime.throwing {
		return undefined_value()
	}
	if !runtime.data_view_require_attached(base) {
		return undefined_value()
	}
	if !runtime.data_view_require_js_range(base.items.len, offset, 2) {
		return undefined_value()
	}
	little := data_view_little_endian(mut runtime, args, 1)!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(f16_value_from_bits(u16(runtime.data_view_read_u16(base, offset, little)!)))
}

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

fn data_view_value_arg_value(values []Value, index int) Value {
	if values.len <= index {
		return undefined_value()
	}
	return values[index]
}
