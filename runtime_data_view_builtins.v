module veloscript_core

import math

const data_view_buffer_key = '__veloscript_data_view_buffer'
const data_view_byte_length_key = '__veloscript_data_view_byte_length'
const data_view_byte_offset_key = '__veloscript_data_view_byte_offset'
const data_view_auto_length_key = '__veloscript_data_view_auto_length'

fn (mut runtime Runtime) data_view_constructor_values(values []Value) !Value {
	if values.len == 0 || !is_array_buffer_value(values[0]) {
		return runtime.throw_type_error('DataView requires an ArrayBuffer')
	}
	byte_offset := runtime.data_view_constructor_index(values, 1, 0)!
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.array_buffer_is_detached(values[0]) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	mut buffer := runtime.current_array_buffer_value(values[0])
	if byte_offset > buffer.items.len {
		return runtime.throw_js_error('RangeError', 'DataView offset out of range')
	}
	auto_length := values.len <= 2 || values[2].kind == .undefined
	byte_length := if !auto_length {
		runtime.data_view_constructor_index(values, 2, 0)!
	} else {
		buffer.items.len - byte_offset
	}
	if runtime.throwing {
		return undefined_value()
	}
	buffer = runtime.current_array_buffer_value(values[0])
	if byte_offset + byte_length > buffer.items.len {
		return runtime.throw_js_error('RangeError', 'DataView offset out of range')
	}
	return data_view_value_with_buffer_auto(buffer.items[byte_offset..byte_offset + byte_length],
		byte_offset, values[0], auto_length)
}

fn data_view_value(bytes []Value) Value {
	return data_view_value_with_offset(bytes, 0)
}

fn data_view_value_with_offset(bytes []Value, byte_offset int) Value {
	return data_view_value_with_buffer(bytes, byte_offset, array_buffer_value(bytes))
}

fn data_view_value_with_buffer(bytes []Value, byte_offset int, buffer Value) Value {
	return data_view_value_with_buffer_auto(bytes, byte_offset, buffer, false)
}

fn data_view_value_with_buffer_auto(bytes []Value, byte_offset int, buffer Value, auto_length bool) Value {
	prototype := builtin_data_view_prototype_object()
	hidden := {
		data_view_buffer_key:      buffer
		data_view_byte_length_key: number_value(bytes.len)
		data_view_byte_offset_key: number_value(byte_offset)
		data_view_auto_length_key: bool_value(auto_length)
	}
	return Value{
		kind:         .object
		text:         'DataView'
		hidden:       hidden
		has_proto:    true
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        bytes.clone()
	}
}

fn is_data_view_value(value Value) bool {
	return value.kind == .object && value.text == 'DataView'
}

fn (mut runtime Runtime) call_data_view_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if !is_data_view_value(receiver) {
		return runtime.throw_type_error('DataView.prototype.${name} receiver is not a DataView')
	}
	return match name {
		'get.buffer' {
			data_view_buffer(receiver)
		}
		'get.byteLength' {
			if !runtime.data_view_require_attached(receiver) {
				return undefined_value()
			}
			length := runtime.data_view_current_byte_length(receiver)
			if runtime.throwing {
				return undefined_value()
			}
			number_value(length)
		}
		'get.byteOffset' {
			if !runtime.data_view_require_attached(receiver) {
				return undefined_value()
			}
			number_value(data_view_byte_offset(receiver))
		}
		'getInt8', 'getUint8', 'getInt16', 'getUint16', 'getInt32', 'getUint32', 'getFloat16',
		'getFloat32', 'getFloat64', 'getBigInt64', 'getBigUint64' {
			runtime.data_view_get_value(name, receiver, values)!
		}
		'setInt8', 'setUint8', 'setInt16', 'setUint16', 'setInt32', 'setUint32', 'setFloat16',
		'setFloat32', 'setFloat64', 'setBigInt64', 'setBigUint64' {
			runtime.data_view_set_value(name, receiver, values)!
		}
		else {
			error('unsupported DataView.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) call_data_view_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'getUint8' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'getInt8' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'setInt8', 'setUint8' {
			runtime.data_view_set_member_value(target, base, args)!
		}
		'getUint16' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'getInt16' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'setInt16', 'setUint16' {
			runtime.data_view_set_member_value(target, base, args)!
		}
		'getInt32' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'getUint32' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'getFloat32' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'getFloat16' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'getBigInt64' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'getBigUint64' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'setInt32', 'setUint32', 'setFloat16', 'setFloat32', 'setBigInt64', 'setBigUint64' {
			runtime.data_view_set_member_value(target, base, args)!
		}
		'getFloat64' {
			runtime.data_view_get_member_value(base, args, target.value)!
		}
		'setFloat64' {
			runtime.data_view_set_member_value(target, base, args)!
		}
		else {
			runtime.call_data_view_object_member(target, base, args)!
		}
	}
}

fn (mut runtime Runtime) data_view_constructor_index(values []Value, index int, default_value int) !int {
	if values.len <= index || values[index].kind == .undefined {
		return default_value
	}
	return runtime.to_index_value(values[index], 'DataView offset')
}

fn data_view_byte_offset(base Value) int {
	value := base.hidden[data_view_byte_offset_key] or { base.fields['byteOffset'] or { return 0 } }
	return int(value.number)
}

fn data_view_buffer(base Value) Value {
	value := base.hidden[data_view_buffer_key] or { object_property_lookup(base, 'buffer') }
	if is_array_buffer_value(value) {
		return value
	}
	return array_buffer_value(base.items)
}

fn data_view_updated_value(base Value, bytes []Value) Value {
	return data_view_value_with_buffer_auto(bytes, data_view_byte_offset(base),
		data_view_buffer(base), data_view_auto_length(base))
}

fn data_view_auto_length(base Value) bool {
	marker := base.hidden[data_view_auto_length_key] or { return false }
	return marker.truthy()
}

fn (mut runtime Runtime) data_view_current_byte_length(base Value) int {
	if !data_view_auto_length(base) {
		return base.items.len
	}
	buffer := runtime.current_array_buffer_value(data_view_buffer(base))
	offset := data_view_byte_offset(base)
	if offset > buffer.items.len {
		runtime.throw_type_error('DataView view is out of bounds')
		return 0
	}
	return buffer.items.len - offset
}

fn (mut runtime Runtime) call_data_view_object_member(target Expr, base Value, args []Expr) !Value {
	method := runtime.object_get_property_value(base, target.value)!
	if runtime.throwing {
		return undefined_value()
	}
	if method.kind == .func {
		return runtime.call_user_function(method, args, base, false)!
	}
	if method.kind == .native_func {
		result, updated_this, updated := runtime.call_callable_value_with_this_update(method,
			runtime.eval_argument_values(args)!, base)!
		if updated && target.args.len > 0 && target.args[0].kind == .identifier {
			runtime.assign_name(target.args[0].value, updated_this)
		}
		return result
	}
	if method.kind != .undefined {
		return runtime.throw_type_error('${target.value} is not callable')
	}
	return runtime.call_object_member(target.value, base, args)
}

fn data_view_little_endian(mut runtime Runtime, args []Expr, index int) !bool {
	if args.len <= index {
		return false
	}
	return runtime.eval_expr(args[index])!.truthy()
}

fn data_view_little_endian_value(values []Value, index int) bool {
	if values.len <= index {
		return false
	}
	return values[index].truthy()
}

fn data_view_require_range(length int, offset int, byte_count int) ! {
	if offset < 0 || offset + byte_count > length {
		return error('DataView offset out of range')
	}
}

fn read_i32_bytes(items []Value, offset int, little bool) !int {
	unsigned := read_u32_bytes(items, offset, little)!
	if unsigned >= (u32(1) << 31) {
		return int(i64(unsigned) - 4294967296)
	}
	return int(unsigned)
}

fn read_u32_bytes(items []Value, offset int, little bool) !u32 {
	data_view_require_range(items.len, offset, 4)!
	bytes := [
		u32(int(items[offset].number) & 0xff),
		u32(int(items[offset + 1].number) & 0xff),
		u32(int(items[offset + 2].number) & 0xff),
		u32(int(items[offset + 3].number) & 0xff),
	]
	if little {
		return (bytes[3] << 24) | (bytes[2] << 16) | (bytes[1] << 8) | bytes[0]
	}
	return (bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3]
}

fn write_i32_bytes(mut items []Value, offset int, value int, little bool) ! {
	write_u32_bytes(mut items, offset, u32(value), little)!
}

fn write_u32_bytes(mut items []Value, offset int, raw u32, little bool) ! {
	data_view_require_range(items.len, offset, 4)!
	bytes := [
		int((raw >> 24) & 0xff),
		int((raw >> 16) & 0xff),
		int((raw >> 8) & 0xff),
		int(raw & 0xff),
	]
	for index in 0 .. 4 {
		target := if little { offset + 3 - index } else { offset + index }
		items[target] = number_value(f64(bytes[index]))
	}
}

fn read_f32_bytes(items []Value, offset int, little bool) !f64 {
	return f64(math.f32_from_bits(read_u32_bytes(items, offset, little)!))
}

fn write_f32_bytes(mut items []Value, offset int, value f64, little bool) ! {
	write_u32_bytes(mut items, offset, math.f32_bits(f32(value)), little)!
}

fn read_f64_bytes(items []Value, offset int, little bool) !f64 {
	return math.f64_from_bits(read_u64_bytes(items, offset, little)!)
}

fn write_f64_bytes(mut items []Value, offset int, value f64, little bool) ! {
	write_u64_bytes(mut items, offset, math.f64_bits(value), little)!
}

fn read_u64_bytes(items []Value, offset int, little bool) !u64 {
	data_view_require_range(items.len, offset, 8)!
	mut raw := u64(0)
	if little {
		for index in 0 .. 8 {
			raw |= u64(int(items[offset + index].number) & 0xff) << (index * 8)
		}
		return raw
	}
	for index in 0 .. 8 {
		raw = (raw << 8) | u64(int(items[offset + index].number) & 0xff)
	}
	return raw
}

fn write_u64_bytes(mut items []Value, offset int, raw u64, little bool) ! {
	data_view_require_range(items.len, offset, 8)!
	for index in 0 .. 8 {
		shift := if little { index * 8 } else { (7 - index) * 8 }
		items[offset + index] = number_value(f64((raw >> shift) & u64(0xff)))
	}
}

fn to_i8_number(value int) int {
	if value >= 128 {
		return value - 256
	}
	return value
}

fn read_u16_bytes(items []Value, offset int, little bool) !int {
	data_view_require_range(items.len, offset, 2)!
	hi := u32(int(items[offset].number) & 0xff)
	lo := u32(int(items[offset + 1].number) & 0xff)
	if little {
		return int((lo << 8) | hi)
	}
	return int((hi << 8) | lo)
}

fn to_i16_number(value int) int {
	if value >= 32768 {
		return value - 65536
	}
	return value
}

fn write_u16_bytes(mut items []Value, offset int, value int, little bool) ! {
	data_view_require_range(items.len, offset, 2)!
	raw := value & 0xffff
	hi := (raw >> 8) & 0xff
	lo := raw & 0xff
	if little {
		items[offset] = number_value(f64(lo))
		items[offset + 1] = number_value(f64(hi))
	} else {
		items[offset] = number_value(f64(hi))
		items[offset + 1] = number_value(f64(lo))
	}
}

fn (mut runtime Runtime) assign_data_view_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}
