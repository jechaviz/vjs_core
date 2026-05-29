module veloscript_core

fn typed_array_owned_buffer_value(view Value) Value {
	buffer := typed_array_buffer_value(view)
	return typed_array_write_items_to_buffer(view, buffer)
}
