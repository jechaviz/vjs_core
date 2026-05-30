module veloscript_core

struct DataViewStorage {
	items  []Value
	offset int
}

fn (runtime Runtime) data_view_storage(base Value, offset int) DataViewStorage {
	buffer := data_view_buffer(base)
	if is_array_buffer_value(buffer) {
		current := runtime.current_array_buffer_value(buffer)
		return DataViewStorage{
			items:  current.items
			offset: data_view_byte_offset(base) + offset
		}
	}
	return DataViewStorage{
		items:  base.items
		offset: offset
	}
}

fn (runtime Runtime) data_view_current_bytes(base Value) []Value {
	storage := runtime.data_view_storage(base, 0)
	mut bytes := base.items.clone()
	for index in 0 .. bytes.len {
		source := storage.offset + index
		if source >= 0 && source < storage.items.len {
			bytes[index] = storage.items[source]
		}
	}
	return bytes
}

fn (runtime Runtime) data_view_byte(base Value, offset int) !Value {
	data_view_require_range(base.items.len, offset, 1)!
	storage := runtime.data_view_storage(base, offset)
	return storage.items[storage.offset]
}

fn (runtime Runtime) data_view_read_u16(base Value, offset int, little bool) !int {
	data_view_require_range(base.items.len, offset, 2)!
	storage := runtime.data_view_storage(base, offset)
	return read_u16_bytes(storage.items, storage.offset, little)
}

fn (runtime Runtime) data_view_read_i32(base Value, offset int, little bool) !int {
	data_view_require_range(base.items.len, offset, 4)!
	storage := runtime.data_view_storage(base, offset)
	return read_i32_bytes(storage.items, storage.offset, little)
}

fn (runtime Runtime) data_view_read_u32(base Value, offset int, little bool) !u32 {
	data_view_require_range(base.items.len, offset, 4)!
	storage := runtime.data_view_storage(base, offset)
	return read_u32_bytes(storage.items, storage.offset, little)
}

fn (runtime Runtime) data_view_read_f32(base Value, offset int, little bool) !f64 {
	data_view_require_range(base.items.len, offset, 4)!
	storage := runtime.data_view_storage(base, offset)
	return read_f32_bytes(storage.items, storage.offset, little)
}

fn (runtime Runtime) data_view_read_f64(base Value, offset int, little bool) !f64 {
	data_view_require_range(base.items.len, offset, 8)!
	storage := runtime.data_view_storage(base, offset)
	return read_f64_bytes(storage.items, storage.offset, little)
}

fn (runtime Runtime) data_view_read_u64(base Value, offset int, little bool) !u64 {
	data_view_require_range(base.items.len, offset, 8)!
	storage := runtime.data_view_storage(base, offset)
	return read_u64_bytes(storage.items, storage.offset, little)
}

fn (mut runtime Runtime) data_view_writeback_value(base Value, view_bytes []Value) Value {
	buffer := data_view_buffer(base)
	if !is_array_buffer_value(buffer) {
		return data_view_updated_value(base, view_bytes)
	}
	current := runtime.current_array_buffer_value(buffer)
	mut buffer_bytes := current.items.clone()
	start := data_view_byte_offset(base)
	for index, value in view_bytes {
		target := start + index
		if target >= 0 && target < buffer_bytes.len {
			buffer_bytes[target] = value
		}
	}
	runtime.array_buffer_value_preserve_identity(current, array_buffer_value_preserve_metadata(current,
		buffer_bytes))
	return data_view_value_with_buffer_auto(view_bytes, start, buffer, data_view_auto_length(base))
}
