module veloscript_core

fn (mut runtime Runtime) data_view_get_value(name string, receiver Value, values []Value) !Value {
	offset := runtime.data_view_offset_index_value(values, 0)!
	if runtime.throwing {
		return undefined_value()
	}
	if !runtime.data_view_require_attached(receiver) {
		return undefined_value()
	}
	if !runtime.data_view_require_js_range(receiver.items.len, offset,
		data_view_getter_byte_count(name)) {
		return undefined_value()
	}
	little := data_view_little_endian_value(values, 1)
	return runtime.data_view_get_at(name, receiver, offset, little)
}

fn (mut runtime Runtime) data_view_get_member_value(base Value, args []Expr, name string) !Value {
	offset := runtime.data_view_offset_index(args, 0)!
	if runtime.throwing {
		return undefined_value()
	}
	if !runtime.data_view_require_attached(base) {
		return undefined_value()
	}
	if !runtime.data_view_require_js_range(base.items.len, offset,
		data_view_getter_byte_count(name)) {
		return undefined_value()
	}
	little := data_view_little_endian(mut runtime, args, 1)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.data_view_get_at(name, base, offset, little)
}

fn (runtime Runtime) data_view_get_at(name string, base Value, offset int, little bool) !Value {
	return match name {
		'getUint8' {
			runtime.data_view_byte(base, offset)!
		}
		'getInt8' {
			number_value(f64(to_i8_number(int(runtime.data_view_byte(base, offset)!.number))))
		}
		'getUint16' {
			number_value(f64(runtime.data_view_read_u16(base, offset, little)!))
		}
		'getInt16' {
			number_value(f64(to_i16_number(runtime.data_view_read_u16(base, offset, little)!)))
		}
		'getUint32' {
			number_value(f64(runtime.data_view_read_u32(base, offset, little)!))
		}
		'getInt32' {
			number_value(f64(runtime.data_view_read_i32(base, offset, little)!))
		}
		'getFloat16' {
			number_value(f16_value_from_bits(u16(runtime.data_view_read_u16(base, offset, little)!)))
		}
		'getFloat32' {
			number_value(runtime.data_view_read_f32(base, offset, little)!)
		}
		'getFloat64' {
			number_value(runtime.data_view_read_f64(base, offset, little)!)
		}
		'getBigInt64' {
			bigint_from_signed_u64(runtime.data_view_read_u64(base, offset, little)!)
		}
		'getBigUint64' {
			bigint_value(runtime.data_view_read_u64(base, offset, little)!.str())
		}
		else {
			error('unsupported DataView.prototype.${name}')
		}
	}
}

fn data_view_getter_byte_count(name string) int {
	return match name {
		'getInt8', 'getUint8' { 1 }
		'getInt16', 'getUint16', 'getFloat16' { 2 }
		'getInt32', 'getUint32', 'getFloat32' { 4 }
		'getBigInt64', 'getBigUint64', 'getFloat64' { 8 }
		else { 0 }
	}
}
