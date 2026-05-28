module veloscript_core

fn (runtime Runtime) array_mutation_accessor_value(receiver Value, key string, setter bool) Value {
	storage_key := if setter { accessor_set_key(key) } else { accessor_get_key(key) }
	if value := receiver.hidden[storage_key] {
		return value
	}
	if receiver.kind == .array {
		if prototype := array_stored_prototype(receiver) {
			if array_prototype_reference_is_live_default(prototype) {
				return object_property_lookup(runtime.current_array_prototype(), storage_key)
			}
		}
	}
	return object_property_lookup(receiver, storage_key)
}

fn array_mutation_allows_data_write(receiver Value, key string) bool {
	if receiver.kind == .array {
		if receiver.frozen {
			return false
		}
		if is_array_index_property_key(key) && !property_descriptor_writable(receiver, 'length')
			&& key.f64() >= array_logical_length_number(receiver) {
			return false
		}
	}
	if receiver.kind == .object && receiver.text == 'String'
		&& array_like_string_object_index_exists(receiver, key) {
		return false
	}
	return object_allows_property_write(receiver, key)
}

fn array_mutation_data_property(receiver Value, key string, value Value) Value {
	return match receiver.kind {
		.array { array_mutation_array_data_property(receiver, key, value) }
		.object, .func, .native_func, .date { array_mutation_object_data_property(receiver, key,
				value) }
		else { receiver }
	}
}

fn array_mutation_array_data_property(receiver Value, key string, value Value) Value {
	if is_array_index_property_key(key) {
		index := int(key.i64())
		if index <= max_host_index_integer {
			return array_mutation_array_host_index(receiver, index, value)
		}
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if key in hidden {
		hidden[key] = value
	} else {
		fields[key] = value
	}
	return value_with_own_properties(receiver, fields, hidden)
}

fn array_mutation_array_host_index(receiver Value, index int, value Value) Value {
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	key := index.str()
	fields.delete(key)
	hidden.delete(key)
	hidden.delete(array_hole_storage_key(index))
	mut items := receiver.items.clone()
	for items.len < index {
		items << undefined_value()
		hidden[array_hole_storage_key(items.len - 1)] = bool_value(true)
	}
	if index == items.len {
		items << value
	} else {
		items[index] = value
	}
	with_items := array_value_preserve_metadata(receiver, items)
	return value_with_own_properties(with_items, fields, hidden)
}

fn array_mutation_object_data_property(receiver Value, key string, value Value) Value {
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if key in hidden {
		hidden[key] = value
	} else {
		fields[key] = value
	}
	return value_with_own_properties(receiver, fields, hidden)
}
