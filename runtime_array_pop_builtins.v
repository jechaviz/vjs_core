module veloscript_core

fn (mut runtime Runtime) array_pop_values(receiver Value) !Value {
	return runtime.array_pop_values_with_ref(receiver, '')
}

fn (mut runtime Runtime) array_pop_values_with_ref(receiver Value, receiver_ref string) !Value {
	if receiver.kind == .str {
		return runtime.throw_type_error('Array.prototype.pop receiver has read-only length')
	}
	object_receiver := runtime.array_callback_receiver(receiver)
	live_ref := if receiver_ref != '' {
		receiver_ref
	} else {
		runtime.array_callback_receiver_ref(object_receiver)
	}
	mut current_receiver := runtime.array_callback_live_receiver(object_receiver, live_ref)
	length := runtime.array_like_length_number_value(current_receiver)!
	if runtime.throwing {
		runtime.clear_array_pop_nested_this_update()
		return undefined_value()
	}
	if length <= 0 {
		current_receiver = runtime.array_callback_live_receiver(object_receiver, live_ref)
		updated := runtime.array_pop_set_length(current_receiver, 0.0, '')!
		runtime.mark_array_pop_receiver_updated(updated)
		return undefined_value()
	}
	new_length := length - 1.0
	key := trim_number(new_length)
	item := runtime.array_like_index_number_value(current_receiver, new_length)!
	if runtime.throwing {
		runtime.clear_array_pop_nested_this_update()
		return undefined_value()
	}
	current_receiver = runtime.array_callback_live_receiver(object_receiver, live_ref)
	updated := runtime.array_pop_set_length(current_receiver, new_length, key)!
	if runtime.throwing {
		runtime.clear_array_pop_nested_this_update()
		return undefined_value()
	}
	runtime.mark_array_pop_receiver_updated(updated)
	return item
}

fn (mut runtime Runtime) clear_array_pop_nested_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}

fn (mut runtime Runtime) mark_array_pop_receiver_updated(updated Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
}

fn (mut runtime Runtime) array_pop_set_length(receiver Value, length f64, delete_key string) !Value {
	if receiver.kind == .array {
		return runtime.array_pop_array_set_length(receiver, length, delete_key)
	}
	if receiver.kind in [.object, .func, .native_func, .date] {
		return runtime.array_pop_object_set_length(receiver, length, delete_key)
	}
	return receiver
}

fn (mut runtime Runtime) array_pop_array_set_length(receiver Value, length f64, delete_key string) !Value {
	if receiver.frozen || !property_descriptor_writable(receiver, 'length') {
		return runtime.throw_type_error('Cannot set array length')
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if delete_key != '' {
		property := own_property(receiver, delete_key)
		if property.exists && !property.configurable {
			return runtime.throw_type_error('Cannot delete non-configurable array index')
		}
		delete_property_storage(mut fields, mut hidden, delete_key)
	}
	delete_array_index_fields_at_or_above(mut fields, length)
	mut items := receiver.items.clone()
	if length <= f64(items.len) {
		items = items[..int(length)].clone()
	}
	with_properties := value_with_own_properties(receiver, fields, hidden)
	return array_value_preserve_metadata_with_length_number(with_properties, items, length)
}

fn (mut runtime Runtime) array_pop_object_set_length(receiver Value, length f64, delete_key string) !Value {
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if delete_key != '' {
		property := own_property(receiver, delete_key)
		if property.exists && !property.configurable {
			return runtime.throw_type_error('Cannot delete non-configurable property')
		}
		delete_property_storage(mut fields, mut hidden, delete_key)
	}
	if runtime.object_set_property_value(receiver, 'length', number_value(length))! {
		if runtime.throwing {
			return undefined_value()
		}
		return value_with_own_properties(receiver, fields, hidden)
	}
	fields['length'] = number_value(length)
	hidden.delete('length')
	hidden.delete(descriptor_writable_key('length'))
	hidden.delete(descriptor_configurable_key('length'))
	return value_with_own_properties(receiver, fields, hidden)
}
