module veloscript_core

struct ArrayPushSetResult {
	value      Value
	via_setter bool
}

fn (mut runtime Runtime) array_push_values(receiver Value, values []Value) !Value {
	if receiver.kind == .str {
		return runtime.throw_type_error('Array.prototype.push receiver has read-only length')
	}
	object_receiver := runtime.array_callback_receiver(receiver)
	receiver_ref := runtime.array_callback_receiver_ref(object_receiver)
	mut current_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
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
		result := runtime.array_push_set_property(current_receiver, key, value, receiver_ref)!
		if runtime.throwing {
			return undefined_value()
		}
		current_receiver = if result.via_setter {
			runtime.array_callback_live_receiver(result.value, receiver_ref)
		} else {
			result.value
		}
		runtime.mark_array_push_receiver_updated(current_receiver)
		length += 1.0
	}
	updated := runtime.array_push_set_length(current_receiver, length)!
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

fn (mut runtime Runtime) array_push_set_property(receiver Value, key string, value Value, receiver_ref string) !ArrayPushSetResult {
	setter := runtime.array_mutation_accessor_value(receiver, key, true)
	if is_callable(setter) {
		runtime.call_callable_value(setter, [value], receiver)!
		return ArrayPushSetResult{
			value:      runtime.array_callback_live_receiver(receiver, receiver_ref)
			via_setter: true
		}
	}
	getter := runtime.array_mutation_accessor_value(receiver, key, false)
	if getter.kind != .undefined {
		runtime.throw_type_error('Cannot set getter-only property')
		return ArrayPushSetResult{
			value: receiver
		}
	}
	if !array_mutation_allows_data_write(receiver, key) {
		runtime.throw_type_error('Cannot set array push property')
		return ArrayPushSetResult{
			value: receiver
		}
	}
	return ArrayPushSetResult{
		value: array_mutation_data_property(receiver, key, value)
	}
}

fn (mut runtime Runtime) array_push_set_length(receiver Value, length f64) !Value {
	if receiver.kind == .array {
		return runtime.array_push_set_array_length(receiver, length)
	}
	if receiver.kind in [.object, .func, .native_func, .date] {
		return runtime.array_push_set_object_length(receiver, length)
	}
	return receiver
}

fn (mut runtime Runtime) array_push_set_array_length(receiver Value, length f64) !Value {
	if receiver.frozen || !property_descriptor_writable(receiver, 'length') {
		return runtime.throw_type_error('Cannot set array length')
	}
	if !is_array_length(length) {
		return runtime.throw_js_error('RangeError', 'Invalid array length')
	}
	return array_value_preserve_metadata_with_length_number(receiver, receiver.items, length)
}

fn (mut runtime Runtime) array_push_set_object_length(receiver Value, length f64) !Value {
	setter := object_property_lookup(receiver, accessor_set_key('length'))
	if is_callable(setter) {
		runtime.call_callable_value(setter, [number_value(length)], receiver)!
		if runtime.throwing {
			return receiver
		}
		return receiver
	}
	getter := object_property_lookup(receiver, accessor_get_key('length'))
	if getter.kind != .undefined {
		return runtime.throw_type_error('Cannot set getter-only length')
	}
	if !object_allows_property_write(receiver, 'length') {
		return runtime.throw_type_error('Cannot set array length')
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if 'length' in hidden {
		hidden['length'] = number_value(length)
	} else {
		fields['length'] = number_value(length)
	}
	return value_with_own_properties(receiver, fields, hidden)
}
