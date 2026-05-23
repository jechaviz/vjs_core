module veloscript_core

import math

const array_buffer_species_getter_native = 'ArrayBuffer.Symbol.species.get'
const array_buffer_prototype_prefix = 'ArrayBuffer.prototype.'

fn is_array_buffer_constructor(name string) bool {
	return name == 'ArrayBuffer' || name == 'SharedArrayBuffer' || name == 'DataView'
}

fn is_array_buffer_native(name string) bool {
	return name.starts_with('Global.') && is_array_buffer_constructor(name.all_after('Global.'))
}

fn builtin_array_buffer_constructor() Value {
	return global_native_function('ArrayBuffer').with_hidden_static_methods({
		'isView':                                               static_native_function('ArrayBuffer',
			'isView')
		'prototype':                                            builtin_array_buffer_prototype_object()
		accessor_get_key(property_key(symbol_species_value())): array_buffer_species_getter()
	})
}

fn builtin_array_buffer_prototype_object() Value {
	return object_value_with_hidden({}, {
		'resize':                          array_buffer_prototype_method('resize', 1)
		'slice':                           array_buffer_prototype_method('slice', 2)
		'sliceToImmutable':                array_buffer_prototype_method('sliceToImmutable', 2)
		'transfer':                        array_buffer_prototype_method('transfer', 0)
		'transferToFixedLength':           array_buffer_prototype_method('transferToFixedLength', 0)
		accessor_get_key('byteLength'):    array_buffer_prototype_getter('byteLength')
		accessor_get_key('detached'):      array_buffer_prototype_getter('detached')
		accessor_get_key('maxByteLength'): array_buffer_prototype_getter('maxByteLength')
		accessor_get_key('resizable'):     array_buffer_prototype_getter('resizable')
	}, 'ArrayBuffer.prototype')
}

fn array_buffer_prototype_method(name string, length int) Value {
	return function_with_metadata(native_function_value('${array_buffer_prototype_prefix}${name}',
		0), name, length)
}

fn array_buffer_species_getter() Value {
	return function_with_metadata(native_function_value(array_buffer_species_getter_native, 0),
		'get [Symbol.species]', 0)
}

fn array_buffer_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('${array_buffer_prototype_prefix}get.${name}',
		0), 'get ${name}', 0)
}

fn is_array_buffer_prototype_native(name string) bool {
	return name.starts_with(array_buffer_prototype_prefix)
}

fn array_buffer_prototype_native_name(name string) string {
	return name.all_after(array_buffer_prototype_prefix)
}

fn builtin_data_view_constructor() Value {
	return global_native_function('DataView')
}

fn (mut runtime Runtime) new_array_buffer_like(name string, args []Expr) !Value {
	return match name {
		'ArrayBuffer' { runtime.array_buffer_constructor_values(runtime.eval_argument_values(args)!) }
		'SharedArrayBuffer' { runtime.shared_array_buffer_constructor_values(runtime.eval_argument_values(args)!) }
		'DataView' { data_view_constructor_values(runtime.eval_argument_values(args)!) }
		else { error('unsupported binary constructor ${name}') }
	}
}

fn array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	if length < 0 {
		return error('ArrayBuffer length must be non-negative')
	}
	resizable := array_buffer_options_resizable(values)
	max_length := array_buffer_max_byte_length(values, length)!
	mut bytes := []Value{cap: length}
	for _ in 0 .. length {
		bytes << number_value(0)
	}
	return array_buffer_value_with_capacity(bytes, max_length, resizable)
}

fn (mut runtime Runtime) array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	if length > 0 {
		runtime.guard_array_items(length, 'ArrayBuffer constructor')!
	}
	return array_buffer_constructor_values(values)!
}

fn array_buffer_options_resizable(values []Value) bool {
	return values.len >= 2 && values[1].kind == .object && has_property(values[1], 'maxByteLength')
}

fn array_buffer_max_byte_length(values []Value, length int) !int {
	if values.len < 2 || values[1].kind == .undefined {
		return length
	}
	options := values[1]
	if options.kind != .object || !has_property(options, 'maxByteLength') {
		return length
	}
	max_length := int(to_number(object_property_lookup(options, 'maxByteLength')))
	if max_length < length {
		return error('ArrayBuffer maxByteLength below byteLength')
	}
	return max_length
}

fn data_view_constructor_values(values []Value) !Value {
	if values.len == 0 || !is_array_buffer_value(values[0]) {
		return error('DataView requires an ArrayBuffer')
	}
	if array_buffer_detached(values[0]) {
		return error('ArrayBuffer is detached')
	}
	byte_offset := data_view_constructor_index(values, 1, 0)!
	if byte_offset > values[0].items.len {
		return error('DataView offset out of range')
	}
	byte_length := if values.len > 2 && values[2].kind != .undefined {
		data_view_constructor_index(values, 2, 0)!
	} else {
		values[0].items.len - byte_offset
	}
	if byte_offset + byte_length > values[0].items.len {
		return error('DataView offset out of range')
	}
	return data_view_value_with_buffer(values[0].items[byte_offset..byte_offset + byte_length],
		byte_offset, values[0])
}

fn array_buffer_value(bytes []Value) Value {
	return array_buffer_value_with_capacity(bytes, bytes.len, false)
}

fn array_buffer_value_with_capacity(bytes []Value, max_byte_length int, resizable bool) Value {
	return array_buffer_value_with_state(bytes, max_byte_length, resizable, false)
}

fn array_buffer_value_with_state(bytes []Value, max_byte_length int, resizable bool, detached bool) Value {
	prototype := builtin_array_buffer_prototype_object()
	return Value{
		kind:         .object
		text:         'ArrayBuffer'
		fields:       {
			'byteLength':    number_value(bytes.len)
			'maxByteLength': number_value(max_byte_length)
			'resizable':     bool_value(resizable)
			'detached':      bool_value(detached)
		}
		has_proto:    true
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        bytes.clone()
	}
}

fn array_buffer_value_preserve_metadata(base Value, bytes []Value) Value {
	mut fields := base.fields.clone()
	fields['byteLength'] = number_value(bytes.len)
	return Value{
		kind:         base.kind
		text:         base.text
		fields:       fields
		hidden:       base.hidden.clone()
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
		items:        bytes.clone()
	}
}

fn array_buffer_detached_value() Value {
	return array_buffer_value_with_state([], 0, false, true)
}

fn array_buffer_detached(base Value) bool {
	return object_property_lookup(base, 'detached').truthy()
}

fn data_view_value(bytes []Value) Value {
	return data_view_value_with_offset(bytes, 0)
}

fn data_view_value_with_offset(bytes []Value, byte_offset int) Value {
	return data_view_value_with_buffer(bytes, byte_offset, array_buffer_value(bytes))
}

fn data_view_value_with_buffer(bytes []Value, byte_offset int, buffer Value) Value {
	return Value{
		kind:   .object
		text:   'DataView'
		fields: {
			'byteLength': number_value(bytes.len)
			'byteOffset': number_value(byte_offset)
			'buffer':     buffer
		}
		items:  bytes.clone()
	}
}

fn is_array_buffer_value(value Value) bool {
	return value.kind == .object
		&& (value.text == 'ArrayBuffer' || value.text == 'SharedArrayBuffer')
}

fn is_data_view_value(value Value) bool {
	return value.kind == .object && value.text == 'DataView'
}

fn call_array_buffer_static_values(name string, values []Value) !Value {
	if name == 'isView' {
		value := first_array_buffer_arg(values)
		is_view := is_data_view_value(value)
			|| (value.kind == .array && is_typed_array_constructor(value.text))
		return bool_value(is_view)
	}
	return error('unsupported ArrayBuffer.${name}')
}

fn first_array_buffer_arg(values []Value) Value {
	if values.len > 0 {
		return values[0]
	}
	return undefined_value()
}

fn (mut runtime Runtime) call_array_buffer_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if !is_array_buffer_value(receiver) {
		return runtime.throw_type_error('ArrayBuffer.prototype.${name} receiver is not an ArrayBuffer')
	}
	return match name {
		'get.byteLength' { number_value(receiver.items.len) }
		'get.detached' { bool_value(array_buffer_detached(receiver)) }
		'get.maxByteLength' { object_property_lookup(receiver, 'maxByteLength') }
		'get.resizable' { bool_value(array_buffer_resizable(receiver)) }
		'slice' { runtime.array_buffer_slice_values(receiver, values)! }
		'sliceToImmutable' { runtime.array_buffer_slice_to_immutable_values(receiver, values)! }
		else { error('unsupported ArrayBuffer.prototype.${name}') }
	}
}

fn (mut runtime Runtime) call_array_buffer_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'slice' {
			runtime.array_buffer_slice_values(base, runtime.eval_argument_values(args)!)!
		}
		'sliceToImmutable' {
			runtime.array_buffer_slice_to_immutable_values(base,
				runtime.eval_argument_values(args)!)!
		}
		'transfer', 'transferToFixedLength' {
			runtime.array_buffer_transfer(target, base, args)!
		}
		'resize' {
			runtime.array_buffer_resize(target, base, args)!
		}
		else {
			error('unsupported ArrayBuffer.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) array_buffer_slice_values(receiver Value, values []Value) !Value {
	if !is_array_buffer_value(receiver) {
		return runtime.throw_type_error('ArrayBuffer.prototype.slice receiver is not an ArrayBuffer')
	}
	if array_buffer_detached(receiver) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	start := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	end := if values.len > 1 { int(to_number(values[1])) } else { receiver.items.len }
	from := clamp_index(start, receiver.items.len)
	to := clamp_index(end, receiver.items.len)
	if to < from {
		return array_buffer_value([])
	}
	return array_buffer_value(receiver.items[from..to])
}

fn (mut runtime Runtime) array_buffer_slice_to_immutable_values(receiver Value, values []Value) !Value {
	if !is_array_buffer_value(receiver) {
		return runtime.throw_type_error('ArrayBuffer.prototype.sliceToImmutable receiver is not an ArrayBuffer')
	}
	if array_buffer_detached(receiver) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	start := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	end := if values.len > 1 { int(to_number(values[1])) } else { receiver.items.len }
	from := clamp_index(start, receiver.items.len)
	to := clamp_index(end, receiver.items.len)
	items := if to < from { []Value{} } else { receiver.items[from..to] }
	return value_with_fields(array_buffer_value(items), {
		'immutable': bool_value(true)
	})
}

fn (mut runtime Runtime) call_data_view_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'getUint8' {
			offset := data_view_offset(mut runtime, args, 0)!
			data_view_byte(base, offset)!
		}
		'getInt8' {
			offset := data_view_offset(mut runtime, args, 0)!
			number_value(f64(to_i8_number(int(data_view_byte(base, offset)!.number))))
		}
		'setUint8' {
			offset := data_view_offset(mut runtime, args, 0)!
			data_view_require_range(base.items.len, offset, 1)!
			value := data_view_value_arg(mut runtime, args, 1)!
			mut bytes := base.items.clone()
			bytes[offset] = number_value(to_uint8_number(to_number(value)))
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'setInt8' {
			offset := data_view_offset(mut runtime, args, 0)!
			data_view_require_range(base.items.len, offset, 1)!
			value := data_view_value_arg(mut runtime, args, 1)!
			mut bytes := base.items.clone()
			bytes[offset] = number_value(to_uint8_number(to_number(value)))
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'getUint16' {
			offset := data_view_offset(mut runtime, args, 0)!
			little := data_view_little_endian(mut runtime, args, 1)!
			number_value(f64(read_u16_bytes(base.items, offset, little)!))
		}
		'getInt16' {
			offset := data_view_offset(mut runtime, args, 0)!
			little := data_view_little_endian(mut runtime, args, 1)!
			number_value(f64(to_i16_number(read_u16_bytes(base.items, offset, little)!)))
		}
		'setUint16' {
			offset := data_view_offset(mut runtime, args, 0)!
			value := int(to_number(data_view_value_arg(mut runtime, args, 1)!))
			little := data_view_little_endian(mut runtime, args, 2)!
			mut bytes := base.items.clone()
			write_u16_bytes(mut bytes, offset, value, little)!
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'setInt16' {
			offset := data_view_offset(mut runtime, args, 0)!
			value := int(to_number(data_view_value_arg(mut runtime, args, 1)!))
			little := data_view_little_endian(mut runtime, args, 2)!
			mut bytes := base.items.clone()
			write_u16_bytes(mut bytes, offset, value, little)!
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'getInt32' {
			offset := data_view_offset(mut runtime, args, 0)!
			little := data_view_little_endian(mut runtime, args, 1)!
			number_value(f64(read_i32_bytes(base.items, offset, little)!))
		}
		'getUint32' {
			offset := data_view_offset(mut runtime, args, 0)!
			little := data_view_little_endian(mut runtime, args, 1)!
			number_value(f64(read_u32_bytes(base.items, offset, little)!))
		}
		'getFloat32' {
			offset := data_view_offset(mut runtime, args, 0)!
			little := data_view_little_endian(mut runtime, args, 1)!
			number_value(read_f32_bytes(base.items, offset, little)!)
		}
		'getFloat16' {
			offset := data_view_offset(mut runtime, args, 0)!
			little := data_view_little_endian(mut runtime, args, 1)!
			number_value(f16_value_from_bits(u16(read_u16_bytes(base.items, offset, little)!)))
		}
		'getBigInt64' {
			offset := data_view_offset(mut runtime, args, 0)!
			little := data_view_little_endian(mut runtime, args, 1)!
			bigint_from_signed_u64(read_u64_bytes(base.items, offset, little)!)
		}
		'getBigUint64' {
			offset := data_view_offset(mut runtime, args, 0)!
			little := data_view_little_endian(mut runtime, args, 1)!
			bigint_value(read_u64_bytes(base.items, offset, little)!.str())
		}
		'setInt32' {
			offset := data_view_offset(mut runtime, args, 0)!
			value := data_view_value_arg(mut runtime, args, 1)!
			little := data_view_little_endian(mut runtime, args, 2)!
			mut bytes := base.items.clone()
			write_u32_bytes(mut bytes, offset, u32(to_int32_value(value)), little)!
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'setUint32' {
			offset := data_view_offset(mut runtime, args, 0)!
			value := data_view_value_arg(mut runtime, args, 1)!
			little := data_view_little_endian(mut runtime, args, 2)!
			mut bytes := base.items.clone()
			write_u32_bytes(mut bytes, offset, to_uint32_value(value), little)!
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'setFloat32' {
			offset := data_view_offset(mut runtime, args, 0)!
			value := to_number(data_view_value_arg(mut runtime, args, 1)!)
			little := data_view_little_endian(mut runtime, args, 2)!
			mut bytes := base.items.clone()
			write_f32_bytes(mut bytes, offset, value, little)!
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'setFloat16' {
			offset := data_view_offset(mut runtime, args, 0)!
			value := to_number(data_view_value_arg(mut runtime, args, 1)!)
			little := data_view_little_endian(mut runtime, args, 2)!
			mut bytes := base.items.clone()
			write_u16_bytes(mut bytes, offset, int(f16_bits_from_f64(value)), little)!
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'setBigInt64' {
			offset := data_view_offset(mut runtime, args, 0)!
			value := data_view_value_arg(mut runtime, args, 1)!
			little := data_view_little_endian(mut runtime, args, 2)!
			mut bytes := base.items.clone()
			write_u64_bytes(mut bytes, offset, bigint_to_u64_wrapped(value)!, little)!
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'setBigUint64' {
			offset := data_view_offset(mut runtime, args, 0)!
			value := data_view_value_arg(mut runtime, args, 1)!
			little := data_view_little_endian(mut runtime, args, 2)!
			mut bytes := base.items.clone()
			write_u64_bytes(mut bytes, offset, bigint_to_u64_wrapped(value)!, little)!
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		'getFloat64' {
			offset := data_view_offset(mut runtime, args, 0)!
			little := data_view_little_endian(mut runtime, args, 1)!
			number_value(read_f64_bytes(base.items, offset, little)!)
		}
		'setFloat64' {
			offset := data_view_offset(mut runtime, args, 0)!
			value := to_number(data_view_value_arg(mut runtime, args, 1)!)
			little := data_view_little_endian(mut runtime, args, 2)!
			mut bytes := base.items.clone()
			write_f64_bytes(mut bytes, offset, value, little)!
			runtime.assign_data_view_receiver(target, data_view_updated_value(base, bytes))
			undefined_value()
		}
		else {
			error('unsupported DataView.prototype.${target.value}')
		}
	}
}

fn data_view_constructor_index(values []Value, index int, default_value int) !int {
	if values.len <= index || values[index].kind == .undefined {
		return default_value
	}
	number := to_number(values[index])
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if number < 0 || !is_finite_number(number) {
		return error('DataView offset out of range')
	}
	return int(number)
}

fn data_view_byte_offset(base Value) int {
	value := base.fields['byteOffset'] or { return 0 }
	return int(value.number)
}

fn data_view_buffer(base Value) Value {
	value := object_property_lookup(base, 'buffer')
	if is_array_buffer_value(value) {
		return value
	}
	return array_buffer_value(base.items)
}

fn data_view_updated_value(base Value, bytes []Value) Value {
	return data_view_value_with_buffer(bytes, data_view_byte_offset(base), data_view_buffer(base))
}

fn data_view_offset(mut runtime Runtime, args []Expr, index int) !int {
	if args.len <= index {
		return 0
	}
	number := to_number(runtime.eval_expr(args[index])!)
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if number < 0 || !is_finite_number(number) {
		return error('DataView offset out of range')
	}
	return int(number)
}

fn data_view_little_endian(mut runtime Runtime, args []Expr, index int) !bool {
	if args.len <= index {
		return false
	}
	return runtime.eval_expr(args[index])!.truthy()
}

fn data_view_value_arg(mut runtime Runtime, args []Expr, index int) !Value {
	if args.len <= index {
		return undefined_value()
	}
	return runtime.eval_expr(args[index])!
}

fn data_view_byte(base Value, offset int) !Value {
	data_view_require_range(base.items.len, offset, 1)!
	return base.items[offset]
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
