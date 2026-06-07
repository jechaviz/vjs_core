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
	post_length_receiver := runtime.array_callback_live_receiver(object_receiver, receiver_ref)
	mut result := runtime.array_species_construct_result(object_receiver, length)!
	if runtime.throwing {
		return undefined_value()
	}
	if is_typed_array_value(post_length_receiver) {
		return runtime.array_map_typed_array_values(post_length_receiver, callback, this_arg,
			length, result)
	}
	if length_number >= f64(runtime.policy.max_array_items)
		&& post_length_receiver.kind in [.array, .object] {
		return runtime.array_map_sparse_values(object_receiver, receiver_ref, callback, this_arg,
			length_number, result)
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

fn (mut runtime Runtime) array_map_typed_array_values(receiver Value, callback Value, this_arg Value, length int, seed Value) !Value {
	mut result := seed
	for index in 0 .. length {
		if index >= runtime.typed_array_current_length(receiver) {
			continue
		}
		item := runtime.typed_array_callback_index_value(receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		mapped := runtime.call_array_callback(callback, this_arg, item, index, receiver)!
		if runtime.throwing {
			return undefined_value()
		}
		result = runtime.array_create_data_property_or_throw(result, index.str(), mapped)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}

fn (mut runtime Runtime) array_map_sparse_values(receiver Value, receiver_ref string, callback Value, this_arg Value, length_number f64, seed Value) !Value {
	mut result := seed
	mut previous := -1
	for {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		index := array_like_sparse_next_index(current_receiver, previous, length_number) or {
			break
		}
		previous = index
		key := index.str()
		if !runtime.array_like_has_property(current_receiver, key) {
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
