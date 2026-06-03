module veloscript_core

fn (mut runtime Runtime) data_view_set_value(name string, receiver Value, values []Value) !Value {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
	if !runtime.data_view_require_mutable(receiver) {
		return undefined_value()
	}
	offset := runtime.data_view_offset_index_value(values, 0)!
	if runtime.throwing {
		return undefined_value()
	}
	raw_value := data_view_value_arg_value(values, 1)
	little := data_view_little_endian_value(values, 2)
	mut bytes := runtime.data_view_current_bytes(receiver)
	match name {
		'setInt8', 'setUint8' {
			number := runtime.to_number_value(raw_value)!
			if runtime.throwing {
				return undefined_value()
			}
			if !runtime.data_view_require_attached(receiver)
				|| !runtime.data_view_require_js_range(receiver.items.len, offset, 1) {
				return undefined_value()
			}
			bytes[offset] = number_value(to_uint8_number(number))
		}
		'setInt16', 'setUint16' {
			number := runtime.to_number_value(raw_value)!
			if runtime.throwing {
				return undefined_value()
			}
			if !runtime.data_view_require_attached(receiver)
				|| !runtime.data_view_require_js_range(receiver.items.len, offset, 2) {
				return undefined_value()
			}
			write_u16_bytes(mut bytes, offset, int(to_uint16_number(number)), little)!
		}
		'setInt32' {
			number := runtime.to_number_value(raw_value)!
			if runtime.throwing {
				return undefined_value()
			}
			if !runtime.data_view_require_attached(receiver)
				|| !runtime.data_view_require_js_range(receiver.items.len, offset, 4) {
				return undefined_value()
			}
			write_u32_bytes(mut bytes, offset, to_uint32_value(number_value(number)), little)!
		}
		'setUint32' {
			number := runtime.to_number_value(raw_value)!
			if runtime.throwing {
				return undefined_value()
			}
			if !runtime.data_view_require_attached(receiver)
				|| !runtime.data_view_require_js_range(receiver.items.len, offset, 4) {
				return undefined_value()
			}
			write_u32_bytes(mut bytes, offset, to_uint32_value(number_value(number)), little)!
		}
		'setFloat16' {
			number := runtime.to_number_value(raw_value)!
			if runtime.throwing {
				return undefined_value()
			}
			if !runtime.data_view_require_attached(receiver)
				|| !runtime.data_view_require_js_range(receiver.items.len, offset, 2) {
				return undefined_value()
			}
			write_u16_bytes(mut bytes, offset, int(f16_bits_from_f64(number)), little)!
		}
		'setFloat32' {
			number := runtime.to_number_value(raw_value)!
			if runtime.throwing {
				return undefined_value()
			}
			if !runtime.data_view_require_attached(receiver)
				|| !runtime.data_view_require_js_range(receiver.items.len, offset, 4) {
				return undefined_value()
			}
			write_f32_bytes(mut bytes, offset, number, little)!
		}
		'setFloat64' {
			number := runtime.to_number_value(raw_value)!
			if runtime.throwing {
				return undefined_value()
			}
			if !runtime.data_view_require_attached(receiver)
				|| !runtime.data_view_require_js_range(receiver.items.len, offset, 8) {
				return undefined_value()
			}
			write_f64_bytes(mut bytes, offset, number, little)!
		}
		'setBigInt64', 'setBigUint64' {
			bigint := runtime.to_bigint_value(raw_value)!
			if runtime.throwing {
				return undefined_value()
			}
			if !runtime.data_view_require_attached(receiver)
				|| !runtime.data_view_require_js_range(receiver.items.len, offset, 8) {
				return undefined_value()
			}
			write_u64_bytes(mut bytes, offset, bigint_to_u64_wrapped_bigint(bigint)!, little)!
		}
		else {
			return error('unsupported DataView.prototype.${name}')
		}
	}

	updated := runtime.data_view_writeback_value(receiver, bytes)
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
	return undefined_value()
}

fn (mut runtime Runtime) data_view_set_member_value(target Expr, base Value, args []Expr) !Value {
	if !runtime.data_view_require_mutable(base) {
		return undefined_value()
	}
	mut values := []Value{cap: args.len}
	for arg in args {
		values << runtime.eval_expr(arg)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	result := runtime.data_view_set_value(target.value, base, values)!
	if runtime.throwing {
		return result
	}
	if runtime.last_call_this_updated {
		runtime.assign_data_view_receiver(target, runtime.last_call_this_value)
	}
	return result
}
