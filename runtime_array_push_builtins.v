module veloscript_core

fn (mut runtime Runtime) array_push_values(receiver Value, values []Value) !Value {
	return runtime.array_push_values_with_ref(receiver, values, '')
}

fn (mut runtime Runtime) array_push_values_with_ref(receiver Value, values []Value, receiver_ref string) !Value {
	if receiver.kind == .str {
		return runtime.throw_type_error('Array.prototype.push receiver has read-only length')
	}
	object_receiver := runtime.array_callback_receiver(receiver)
	live_ref := if receiver_ref != '' {
		receiver_ref
	} else {
		runtime.array_callback_receiver_ref(object_receiver)
	}
	mut current_receiver := runtime.array_callback_live_receiver(object_receiver, live_ref)
	mut length := runtime.array_like_length_number_value(current_receiver)!
	if runtime.throwing {
		runtime.clear_array_push_nested_this_update()
		return undefined_value()
	}
	if length + f64(values.len) > js_max_safe_integer {
		return runtime.throw_type_error('Array.prototype.push length exceeds maximum safe integer')
	}
	if runtime.array_push_can_use_dense_fast_path(current_receiver, length) {
		updated := array_push_dense_fast_value(current_receiver, values, length)
		runtime.mark_array_push_receiver_updated(updated)
		return number_value(length + f64(values.len))
	}
	for value in values {
		key := trim_number(length)
		result := runtime.array_mutation_set_property(current_receiver, key, value, live_ref,
			'push')!
		if runtime.throwing {
			return undefined_value()
		}
		current_receiver = if result.via_setter {
			runtime.array_callback_live_receiver(result.value, live_ref)
		} else {
			result.value
		}
		runtime.mark_array_push_receiver_updated(current_receiver)
		length += 1.0
	}
	updated := runtime.array_mutation_set_length(current_receiver, length)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.mark_array_push_receiver_updated(updated)
	return number_value(length)
}

fn (mut runtime Runtime) clear_array_push_nested_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}

fn (mut runtime Runtime) mark_array_push_receiver_updated(updated Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
}

fn (runtime Runtime) array_push_can_use_dense_fast_path(receiver Value, length f64) bool {
	if receiver.kind != .array || receiver.text == 'Arguments' || is_typed_array_value(receiver) {
		return false
	}
	if receiver.frozen || !property_descriptor_writable(receiver, 'length') {
		return false
	}
	if length != f64(receiver.items.len) || receiver.fields.len != 0 {
		return false
	}
	if value_has_accessor_storage(receiver) || array_has_hole_storage(receiver) {
		return false
	}
	prototype := array_stored_prototype(receiver) or { return true }
	if !array_prototype_reference_is_live_default(prototype) {
		return false
	}
	current_array_prototype := runtime.current_array_prototype()
	if !array_prototype_reference_is_live_default(current_array_prototype)
		|| value_has_accessor_storage(current_array_prototype) {
		return false
	}
	object_prototype := runtime.current_constructor_prototype_existing('Object') or { return true }
	return !value_has_accessor_storage(object_prototype)
}

fn array_push_dense_fast_value(receiver Value, values []Value, length f64) Value {
	mut items := receiver.items.clone()
	items << values
	return array_value_preserve_metadata_owned_with_length_number(receiver, items, length +
		f64(values.len))
}

fn value_has_accessor_storage(value Value) bool {
	for key, _ in value.hidden {
		if is_accessor_storage_key(key) {
			return true
		}
	}
	return false
}

fn array_has_hole_storage(value Value) bool {
	for key, _ in value.hidden {
		if key.starts_with(array_hole_storage_prefix) {
			return true
		}
	}
	return false
}
