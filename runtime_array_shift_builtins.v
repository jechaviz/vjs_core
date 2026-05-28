module veloscript_core

fn (mut runtime Runtime) array_shift_values(receiver Value) !Value {
	if receiver.kind == .str {
		return runtime.throw_type_error('Array.prototype.shift receiver has read-only length')
	}
	object_receiver := runtime.array_callback_receiver(receiver)
	receiver_ref := runtime.array_callback_receiver_ref(object_receiver)
	mut current_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
	length := runtime.array_like_length_number_value(current_receiver)!
	if runtime.throwing {
		runtime.clear_array_shift_nested_this_update()
		return undefined_value()
	}
	if length <= 0 {
		updated := runtime.array_mutation_set_length(current_receiver, 0.0)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.mark_array_shift_receiver_updated(updated)
		return undefined_value()
	}
	first := runtime.array_shift_get_property(current_receiver, '0')!
	if runtime.throwing {
		runtime.clear_array_shift_nested_this_update()
		return undefined_value()
	}
	current_receiver = runtime.array_shift_live_receiver(object_receiver, current_receiver,
		receiver_ref)
	mut from_index := 1.0
	for from_index < length {
		from_key := trim_number(from_index)
		to_key := trim_number(from_index - 1.0)
		from_exists := runtime.array_shift_has_property(current_receiver, from_key)!
		if runtime.throwing {
			return undefined_value()
		}
		if from_exists {
			from_value := runtime.array_shift_get_property(current_receiver, from_key)!
			if runtime.throwing {
				return undefined_value()
			}
			current_receiver = runtime.array_shift_live_receiver(object_receiver, current_receiver,
				receiver_ref)
			current_receiver = runtime.array_shift_set_property(current_receiver, to_key,
				from_value, receiver_ref)!
		} else {
			current_receiver = runtime.array_shift_delete_property(current_receiver, to_key,
				receiver_ref)!
		}
		if runtime.throwing {
			return undefined_value()
		}
		from_index += 1.0
	}
	last_key := trim_number(length - 1.0)
	current_receiver =
		runtime.array_shift_delete_property(current_receiver, last_key, receiver_ref)!
	if runtime.throwing {
		return undefined_value()
	}
	length_setter := array_shift_length_uses_setter(current_receiver)
	updated := runtime.array_mutation_set_length(current_receiver, length - 1.0)!
	if runtime.throwing {
		return undefined_value()
	}
	final_receiver := if length_setter {
		runtime.array_shift_live_receiver(object_receiver, updated, receiver_ref)
	} else {
		updated
	}
	runtime.mark_array_shift_receiver_updated(final_receiver)
	return first
}

fn (mut runtime Runtime) array_shift_has_property(receiver Value, key string) !bool {
	if receiver.kind == .proxy {
		return runtime.proxy_has(receiver, key)
	}
	return runtime.array_like_has_property(receiver, key)
}

fn (mut runtime Runtime) array_shift_get_property(receiver Value, key string) !Value {
	if receiver.kind == .proxy {
		return runtime.proxy_get(receiver, key)
	}
	return runtime.array_like_index_number_value(receiver, key.f64())
}

fn (mut runtime Runtime) array_shift_set_property(receiver Value, key string, value Value, receiver_ref string) !Value {
	result := runtime.array_mutation_set_property(receiver, key, value, receiver_ref, 'shift')!
	if runtime.throwing {
		return receiver
	}
	return runtime.array_shift_commit_receiver(receiver_ref, result.value)
}

fn (mut runtime Runtime) array_shift_delete_property(receiver Value, key string, receiver_ref string) !Value {
	updated := runtime.array_mutation_delete_property(receiver, key)!
	if runtime.throwing {
		return receiver
	}
	return runtime.array_shift_commit_receiver(receiver_ref, updated)
}

fn array_shift_length_uses_setter(receiver Value) bool {
	if receiver.kind !in [.object, .func, .native_func, .date] {
		return false
	}
	return is_callable(object_property_lookup(receiver, accessor_set_key('length')))
}

fn (mut runtime Runtime) array_shift_commit_receiver(receiver_ref string, updated Value) Value {
	runtime.mark_array_shift_receiver_updated(updated)
	if receiver_ref == '' {
		return updated
	}
	runtime.assign_name(receiver_ref, updated)
	return runtime.lookup(receiver_ref) or { updated }
}

fn (mut runtime Runtime) array_shift_live_receiver(original Value, current Value, receiver_ref string) Value {
	if receiver_ref == '' {
		return current
	}
	return runtime.array_callback_live_receiver(original, receiver_ref)
}

fn (mut runtime Runtime) clear_array_shift_nested_this_update() {
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}

fn (mut runtime Runtime) mark_array_shift_receiver_updated(updated Value) {
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = updated
}
