module veloscript_core

fn typed_array_buffer_ref_name(view Value) ?string {
	ref := view.hidden[typed_array_buffer_ref_key] or { return none }
	if ref.kind != .str {
		return none
	}
	return ref.text
}

fn typed_array_byte_offset_value(view Value) int {
	offset := view.hidden[typed_array_byte_offset_key] or { return 0 }
	if offset.kind != .number || offset.number < 0 {
		return 0
	}
	return int(offset.number)
}

fn (runtime Runtime) typed_array_current_length(view Value) int {
	buffer := runtime.typed_array_backing_buffer(view) or { return array_logical_length(view) }
	if runtime.array_buffer_is_detached(buffer) {
		return 0
	}
	if object_property_lookup(view, 'fixedLength').truthy() {
		byte_end := typed_array_byte_offset_value(view) +
			array_logical_length(view) * typed_array_bytes(view.text)
		if byte_end > buffer.items.len {
			return 0
		}
		return array_logical_length(view)
	}
	offset := typed_array_byte_offset_value(view)
	if offset >= buffer.items.len {
		return 0
	}
	return (buffer.items.len - offset) / typed_array_bytes(view.text)
}

fn (mut runtime Runtime) typed_array_current_index_value(view Value, index int) !Value {
	if index < 0 {
		return undefined_value()
	}
	buffer := runtime.typed_array_backing_buffer(view) or {
		return typed_array_index_value(view, index)
	}
	if runtime.array_buffer_is_detached(buffer) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	if object_property_lookup(view, 'fixedLength').truthy() {
		byte_end := typed_array_byte_offset_value(view) +
			array_logical_length(view) * typed_array_bytes(view.text)
		if byte_end > buffer.items.len {
			return undefined_value()
		}
	}
	byte_index := typed_array_byte_offset_value(view) + index * typed_array_bytes(view.text)
	byte_count := typed_array_bytes(view.text)
	if byte_index < 0 || byte_index + byte_count > buffer.items.len {
		return undefined_value()
	}
	return typed_array_element(view.text, buffer.items[byte_index])!
}

fn (mut runtime Runtime) typed_array_current_items(view Value) ![]Value {
	length := runtime.typed_array_current_length(view)
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << runtime.typed_array_current_index_value(view, index)!
	}
	return items
}

fn typed_array_index_value(view Value, index int) Value {
	if index < 0 || index >= array_logical_length(view) {
		return undefined_value()
	}
	if array_index_is_materialized(view, index) {
		return view.items[index]
	}
	return object_property_lookup(view, index.str())
}

fn (runtime Runtime) typed_array_buffer_receiver_value(view Value) Value {
	return runtime.typed_array_backing_buffer(view) or { typed_array_buffer_value(view) }
}

fn (runtime Runtime) typed_array_backing_buffer(view Value) ?Value {
	buffer_value := view.hidden[typed_array_buffer_value_key] or { Value{} }
	if is_array_buffer_value(buffer_value) {
		return runtime.current_array_buffer_value(buffer_value)
	}
	name := typed_array_buffer_ref_name(view) or { return none }
	buffer := runtime.lookup(name) or { return none }
	if !is_array_buffer_value(buffer) {
		return none
	}
	return buffer
}
