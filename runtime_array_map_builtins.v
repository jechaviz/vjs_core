module veloscript_core

fn (mut runtime Runtime) array_map_values(receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		return runtime.throw_type_error('Array.prototype.map receiver is not object coercible')
	}
	object_receiver := runtime.array_callback_receiver(receiver)
	receiver_ref := runtime.array_callback_receiver_ref(object_receiver)
	length_number := runtime.array_like_length_number_value(object_receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	if length_number > js_max_array_length {
		return runtime.throw_js_error('RangeError', 'Array.prototype.map length too large')
	}
	length := int(length_number)
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	mut result := runtime.array_species_construct_result(object_receiver, length)!
	if runtime.throwing {
		return undefined_value()
	}
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
		key := index.str()
		exists := if current_receiver.kind == .proxy {
			runtime.proxy_has(current_receiver, key)!
		} else {
			runtime.array_like_has_property(current_receiver, key)
		}
		if !exists {
			continue
		}
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		mapped := runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!
		if runtime.throwing {
			return undefined_value()
		}
		result = runtime.array_create_data_property_or_throw(result, key, mapped)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}
