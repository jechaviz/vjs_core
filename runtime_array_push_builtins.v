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
