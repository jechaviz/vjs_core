module veloscript_core

fn is_array_buffer_constructor(name string) bool {
	return name == 'ArrayBuffer' || name == 'DataView'
}

fn is_array_buffer_native(name string) bool {
	return name.starts_with('Global.') && is_array_buffer_constructor(name.all_after('Global.'))
}

fn builtin_array_buffer_constructor() Value {
	return global_native_function('ArrayBuffer').with_hidden_static_methods({
		'isView': static_native_function('ArrayBuffer', 'isView')
	})
}

fn builtin_data_view_constructor() Value {
	return global_native_function('DataView')
}

fn (mut runtime Runtime) new_array_buffer_like(name string, args []Expr) !Value {
	return match name {
		'ArrayBuffer' { array_buffer_constructor_values(runtime.eval_argument_values(args)!) }
		'DataView' { data_view_constructor_values(runtime.eval_argument_values(args)!) }
		else { error('unsupported binary constructor ${name}') }
	}
}

fn array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	if length < 0 {
		return error('ArrayBuffer length must be non-negative')
	}
	mut bytes := []Value{cap: length}
	for _ in 0 .. length {
		bytes << number_value(0)
	}
	return array_buffer_value(bytes)
}

fn data_view_constructor_values(values []Value) !Value {
	if values.len == 0 || !is_array_buffer_value(values[0]) {
		return error('DataView requires an ArrayBuffer')
	}
	return data_view_value(values[0].items)
}

fn array_buffer_value(bytes []Value) Value {
	return Value{
		kind:   .object
		text:   'ArrayBuffer'
		fields: {
			'byteLength': number_value(bytes.len)
		}
		items:  bytes.clone()
	}
}

fn data_view_value(bytes []Value) Value {
	return Value{
		kind:   .object
		text:   'DataView'
		fields: {
			'byteLength': number_value(bytes.len)
		}
		items:  bytes.clone()
	}
}

fn is_array_buffer_value(value Value) bool {
	return value.kind == .object && value.text == 'ArrayBuffer'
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

fn (mut runtime Runtime) call_array_buffer_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'slice' {
			mut start := 0
			if args.len > 0 {
				start = int(runtime.eval_expr(args[0])!.number)
			}
			mut end := base.items.len
			if args.len > 1 {
				end = int(runtime.eval_expr(args[1])!.number)
			}
			from := clamp_index(start, base.items.len)
			to := clamp_index(end, base.items.len)
			if to < from {
				array_buffer_value([])
			} else {
				array_buffer_value(base.items[from..to])
			}
		}
		else {
			error('unsupported ArrayBuffer.prototype.${target.value}')
		}
	}
}

fn (mut runtime Runtime) call_data_view_member(target Expr, base Value, args []Expr) !Value {
	return match target.value {
		'getUint8' {
			offset := data_view_offset(mut runtime, args, 0)!
			data_view_byte(base, offset)!
		}
		'setUint8' {
			offset := data_view_offset(mut runtime, args, 0)!
			mut value := undefined_value()
			if args.len > 1 {
				value = runtime.eval_expr(args[1])!
			}
			mut bytes := base.items.clone()
			bytes[offset] = number_value(to_uint8_number(to_number(value)))
			runtime.assign_data_view_receiver(target, bytes)
			undefined_value()
		}
		'getInt32' {
			offset := data_view_offset(mut runtime, args, 0)!
			mut little := false
			if args.len > 1 {
				little = runtime.eval_expr(args[1])!.truthy()
			}
			number_value(f64(read_i32_bytes(base.items, offset, little)!))
		}
		'setInt32' {
			offset := data_view_offset(mut runtime, args, 0)!
			mut value := 0
			if args.len > 1 {
				value = int(to_number(runtime.eval_expr(args[1])!))
			}
			mut little := false
			if args.len > 2 {
				little = runtime.eval_expr(args[2])!.truthy()
			}
			mut bytes := base.items.clone()
			write_i32_bytes(mut bytes, offset, value, little)!
			runtime.assign_data_view_receiver(target, bytes)
			undefined_value()
		}
		else {
			error('unsupported DataView.prototype.${target.value}')
		}
	}
}

fn data_view_offset(mut runtime Runtime, args []Expr, index int) !int {
	mut offset := 0
	if args.len > index {
		offset = int(to_number(runtime.eval_expr(args[index])!))
	}
	if offset < 0 {
		return error('DataView offset out of range')
	}
	return offset
}

fn data_view_byte(base Value, offset int) !Value {
	if offset < 0 || offset >= base.items.len {
		return error('DataView offset out of range')
	}
	return base.items[offset]
}

fn read_i32_bytes(items []Value, offset int, little bool) !int {
	if offset < 0 || offset + 4 > items.len {
		return error('DataView offset out of range')
	}
	bytes := [
		u32(int(items[offset].number) & 0xff),
		u32(int(items[offset + 1].number) & 0xff),
		u32(int(items[offset + 2].number) & 0xff),
		u32(int(items[offset + 3].number) & 0xff),
	]
	unsigned := if little {
		(bytes[3] << 24) | (bytes[2] << 16) | (bytes[1] << 8) | bytes[0]
	} else {
		(bytes[0] << 24) | (bytes[1] << 16) | (bytes[2] << 8) | bytes[3]
	}
	if unsigned >= (u32(1) << 31) {
		return int(i64(unsigned) - 4294967296)
	}
	return int(unsigned)
}

fn write_i32_bytes(mut items []Value, offset int, value int, little bool) ! {
	if offset < 0 || offset + 4 > items.len {
		return error('DataView offset out of range')
	}
	raw := u32(value)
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

fn (mut runtime Runtime) assign_data_view_receiver(target Expr, bytes []Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, data_view_value(bytes))
	}
}
