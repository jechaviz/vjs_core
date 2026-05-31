module veloscript_core

const typed_array_materialized_prefix = '__veloscript_typed_array_materialized__:'
const typed_array_buffer_materialized_prefix = '__veloscript_typed_array_buffer_materialized__:'

fn typed_array_materialized_key(index int) string {
	return '${typed_array_materialized_prefix}${index}'
}

fn typed_array_buffer_materialized_key(name string, byte_index int) string {
	return '${typed_array_buffer_materialized_prefix}${name}:${byte_index}'
}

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
	if typed_array_is_fixed_length(view) {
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
	if typed_array_is_fixed_length(view) {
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
	if stored := buffer.hidden[typed_array_buffer_materialized_key(view.text, byte_index)] {
		return stored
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

fn (mut runtime Runtime) typed_array_set_current_index(view Value, index int, value Value) !Value {
	stored := runtime.typed_array_coerce_element(view.text, value)!
	if runtime.throwing {
		return view
	}
	return runtime.typed_array_store_current_index(view, index, stored)!
}

fn (mut runtime Runtime) typed_array_store_current_index(view Value, index int, stored Value) !Value {
	length := runtime.typed_array_current_length(view)
	if index < 0 || index >= length {
		return view
	}
	mut updated_items := view.items.clone()
	if index < updated_items.len {
		updated_items[index] = stored
	}
	mut hidden := view.hidden.clone()
	hidden[typed_array_materialized_key(index)] = bool_value(true)
	marked := value_with_own_properties(view, view.fields, hidden)
	updated := array_value_preserve_metadata_with_length(marked, updated_items, length)
	buffer := runtime.typed_array_backing_buffer(view) or { return updated }
	if runtime.array_buffer_is_detached(buffer) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	byte_index := typed_array_byte_offset_value(view) + index * typed_array_bytes(view.text)
	if byte_index < 0 || byte_index >= buffer.items.len {
		return updated
	}
	mut bytes := buffer.items.clone()
	mut buffer_hidden := buffer.hidden.clone()
	bytes[byte_index] = typed_array_low_byte(stored)
	buffer_hidden[typed_array_buffer_materialized_key(view.text, byte_index)] = stored
	mut materialized_buffer := array_buffer_value_preserve_metadata(buffer, bytes)
	materialized_buffer = value_with_own_properties(materialized_buffer,
		materialized_buffer.fields, buffer_hidden)
	updated_buffer := runtime.array_buffer_value_preserve_identity(buffer, materialized_buffer)
	if ref := typed_array_buffer_ref_name(view) {
		runtime.assign_name(ref, updated_buffer)
	}
	if typed_array_buffer_value_key in updated.hidden {
		mut updated_hidden := updated.hidden.clone()
		updated_hidden[typed_array_buffer_value_key] = updated_buffer
		return value_with_own_properties(updated, updated.fields, updated_hidden)
	}
	return updated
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

fn (mut runtime Runtime) typed_array_buffer_receiver_value(view Value) Value {
	buffer := runtime.typed_array_backing_buffer(view) or { typed_array_owned_buffer_value(view) }
	if _ := array_buffer_identity(buffer) {
		return buffer
	}
	identified := runtime.array_buffer_value_with_identity(buffer)
	mut hidden := view.hidden.clone()
	hidden[typed_array_buffer_value_key] = identified
	hidden[typed_array_byte_offset_key] = number_value(0)
	hidden[typed_array_fixed_length_key] = bool_value(true)
	updated := value_with_own_properties(view, view.fields, hidden)
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
	runtime.last_property_receiver_updated = true
	runtime.last_property_receiver_value = updated
	return identified
}

fn (runtime Runtime) typed_array_byte_length_value(view Value) Value {
	return number_value(runtime.typed_array_current_length(view) * typed_array_bytes(view.text))
}

fn (runtime Runtime) typed_array_byte_offset_getter_value(view Value) Value {
	if buffer := runtime.typed_array_backing_buffer(view) {
		if runtime.array_buffer_is_detached(buffer) || runtime.typed_array_view_out_of_bounds(view) {
			return number_value(0)
		}
	}
	return number_value(typed_array_byte_offset_value(view))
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
