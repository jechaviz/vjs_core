module veloscript_core

fn shared_array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	if length < 0 {
		return error('SharedArrayBuffer length must be non-negative')
	}
	return shared_array_buffer_value_with_length(length)
}

fn (mut runtime Runtime) shared_array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 {
		runtime.to_index_value(values[0], 'SharedArrayBuffer length')!
	} else {
		0
	}
	if runtime.throwing {
		return undefined_value()
	}
	option := runtime.array_buffer_max_byte_length_option(values, length)!
	if runtime.throwing {
		return undefined_value()
	}
	if option.max_length > 0 {
		runtime.guard_array_items(option.max_length, 'SharedArrayBuffer constructor') or {
			return runtime.throw_js_error('RangeError', 'SharedArrayBuffer allocation failed')
		}
	}
	return runtime.array_buffer_value_with_identity(shared_array_buffer_value_with_capacity(length,
		option.max_length, option.resizable))
}

fn shared_array_buffer_value_with_length(length int) Value {
	return shared_array_buffer_value_with_capacity(length, length, false)
}

fn shared_array_buffer_value(bytes []Value) Value {
	return shared_array_buffer_value_from_bytes(bytes, bytes.len, false)
}

fn shared_array_buffer_value_with_capacity(length int, max_byte_length int, growable bool) Value {
	mut bytes := []Value{cap: length}
	for _ in 0 .. length {
		bytes << number_value(0)
	}
	return shared_array_buffer_value_from_bytes(bytes, max_byte_length, growable)
}

fn shared_array_buffer_value_from_bytes(bytes []Value, max_byte_length int, growable bool) Value {
	prototype := builtin_shared_array_buffer_prototype_object()
	return Value{
		kind:         .object
		text:         'SharedArrayBuffer'
		hidden:       {
			array_buffer_max_byte_length_key: number_value(max_byte_length)
			array_buffer_resizable_key:       bool_value(growable)
		}
		has_proto:    true
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        bytes.clone()
	}
}

fn (mut runtime Runtime) call_shared_array_buffer_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if !is_shared_array_buffer_value(receiver) {
		return runtime.throw_type_error('SharedArrayBuffer.prototype.${name} receiver is not a SharedArrayBuffer')
	}
	return match name {
		'get.byteLength' {
			number_value(receiver.items.len)
		}
		'get.growable' {
			bool_value(array_buffer_resizable(receiver))
		}
		'get.maxByteLength' {
			array_buffer_metadata_number(receiver, array_buffer_max_byte_length_key,
				'maxByteLength')
		}
		'grow' {
			runtime.shared_array_buffer_grow_values(receiver, values)!
		}
		'slice' {
			runtime.array_buffer_slice_values(receiver, values)!
		}
		else {
			error('unsupported SharedArrayBuffer.prototype.${name}')
		}
	}
}

fn (mut runtime Runtime) shared_array_buffer_grow_values(receiver Value, values []Value) !Value {
	if !array_buffer_resizable(receiver) {
		return runtime.throw_type_error('SharedArrayBuffer is not growable')
	}
	new_length := if values.len > 0 {
		runtime.to_index_value(values[0], 'SharedArrayBuffer grow length')!
	} else {
		0
	}
	if runtime.throwing {
		return undefined_value()
	}
	if new_length < receiver.items.len {
		return runtime.throw_js_error('RangeError', 'SharedArrayBuffer cannot shrink')
	}
	max_length := int(array_buffer_metadata_number(receiver, array_buffer_max_byte_length_key,
		'maxByteLength').number)
	if new_length > max_length {
		return runtime.throw_js_error('RangeError', 'SharedArrayBuffer grow length out of range')
	}
	mut bytes := receiver.items.clone()
	for bytes.len < new_length {
		bytes << number_value(0)
	}
	updated := runtime.array_buffer_value_preserve_identity(receiver, array_buffer_value_preserve_metadata(receiver,
		bytes))
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
	return undefined_value()
}
