module veloscript_core

fn shared_array_buffer_constructor_values(values []Value) !Value {
	length := if values.len > 0 { int(to_number(values[0])) } else { 0 }
	if length < 0 {
		return error('SharedArrayBuffer length must be non-negative')
	}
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
