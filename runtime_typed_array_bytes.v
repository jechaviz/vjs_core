module veloscript_core

const typed_array_buffer_little_endian = true

fn typed_array_element_from_buffer(name string, buffer Value, byte_index int) !Value {
	byte_count := typed_array_bytes(name)
	if byte_count <= 0 || byte_index < 0 || byte_index + byte_count > buffer.items.len {
		return typed_array_zero_element(name)
	}
	return typed_array_element_from_bytes(name, buffer.items, byte_index)
}

fn typed_array_element_from_bytes(name string, bytes []Value, byte_index int) !Value {
	return match name {
		'Int8Array', 'Uint8Array', 'Uint8ClampedArray' {
			typed_array_element(name, bytes[byte_index])!
		}
		'Int16Array' {
			number_value(f64(to_i16_number(read_u16_bytes(bytes, byte_index,
				typed_array_buffer_little_endian)!)))
		}
		'Uint16Array' {
			number_value(f64(read_u16_bytes(bytes, byte_index, typed_array_buffer_little_endian)!))
		}
		'Float16Array' {
			number_value(f16_value_from_bits(u16(read_u16_bytes(bytes, byte_index,
				typed_array_buffer_little_endian)!)))
		}
		'Int32Array' {
			number_value(f64(read_i32_bytes(bytes, byte_index, typed_array_buffer_little_endian)!))
		}
		'Uint32Array' {
			number_value(f64(read_u32_bytes(bytes, byte_index, typed_array_buffer_little_endian)!))
		}
		'Float32Array' {
			number_value(read_f32_bytes(bytes, byte_index, typed_array_buffer_little_endian)!)
		}
		'Float64Array' {
			number_value(read_f64_bytes(bytes, byte_index, typed_array_buffer_little_endian)!)
		}
		'BigInt64Array' {
			bigint_from_signed_u64(read_u64_bytes(bytes, byte_index,
				typed_array_buffer_little_endian)!)
		}
		'BigUint64Array' {
			bigint_value(read_u64_bytes(bytes, byte_index, typed_array_buffer_little_endian)!.str())
		}
		else {
			typed_array_zero_element(name)
		}
	}
}

fn typed_array_element_bytes(name string, value Value) []Value {
	byte_count := typed_array_bytes(name)
	mut bytes := []Value{len: byte_count, init: number_value(0)}
	typed_array_write_element_bytes(mut bytes, 0, name, value) or {}
	return bytes
}

fn typed_array_write_element_bytes(mut bytes []Value, byte_index int, name string, value Value) ! {
	byte_count := typed_array_bytes(name)
	if byte_count <= 0 {
		return
	}
	data_view_require_range(bytes.len, byte_index, byte_count)!
	stored := typed_array_element(name, value)!
	match name {
		'Int8Array', 'Uint8Array', 'Uint8ClampedArray' {
			bytes[byte_index] = typed_array_low_byte(stored)
		}
		'Int16Array', 'Uint16Array' {
			write_u16_bytes(mut bytes, byte_index, int(to_uint16_number(to_number(stored))),
				typed_array_buffer_little_endian)!
		}
		'Float16Array' {
			write_u16_bytes(mut bytes, byte_index, int(f16_bits_from_f64(to_number(stored))),
				typed_array_buffer_little_endian)!
		}
		'Int32Array', 'Uint32Array' {
			write_u32_bytes(mut bytes, byte_index, to_uint32_value(stored),
				typed_array_buffer_little_endian)!
		}
		'Float32Array' {
			write_f32_bytes(mut bytes, byte_index, to_number(stored),
				typed_array_buffer_little_endian)!
		}
		'Float64Array' {
			write_f64_bytes(mut bytes, byte_index, to_number(stored),
				typed_array_buffer_little_endian)!
		}
		'BigInt64Array', 'BigUint64Array' {
			write_u64_bytes(mut bytes, byte_index, bigint_to_u64_wrapped_bigint(stored)!,
				typed_array_buffer_little_endian)!
		}
		else {}
	}
}

fn typed_array_buffer_with_raw_bytes(buffer Value, bytes []Value) Value {
	mut updated := array_buffer_value_preserve_metadata(buffer, bytes)
	mut hidden := map[string]Value{}
	for key, value in updated.hidden {
		if !key.starts_with(typed_array_buffer_materialized_prefix) {
			hidden[key] = value
		}
	}
	return value_with_own_properties(updated, updated.fields, hidden)
}
