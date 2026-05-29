module veloscript_core

fn shared_array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	if length < 0 {
		return error('SharedArrayBuffer length must be non-negative')
	}
	return shared_array_buffer_value_with_length(length)
}

fn (mut runtime Runtime) shared_array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	if length > 0 {
		runtime.guard_array_items(length, 'SharedArrayBuffer constructor')!
	}
	return runtime.array_buffer_value_with_identity(shared_array_buffer_value_with_length(length))
}

fn shared_array_buffer_value_with_length(length int) Value {
	mut bytes := []Value{cap: length}
	for _ in 0 .. length {
		bytes << number_value(0)
	}
	return shared_array_buffer_value(bytes)
}

fn shared_array_buffer_value(bytes []Value) Value {
	return Value{
		kind:   .object
		text:   'SharedArrayBuffer'
		fields: {
			'byteLength': number_value(bytes.len)
		}
		items:  bytes.clone()
	}
}
