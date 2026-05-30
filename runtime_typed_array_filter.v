module veloscript_core

fn (mut runtime Runtime) typed_array_filter_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.filter')!
	if runtime.throwing {
		return undefined_value()
	}
	receiver_ref := runtime.array_callback_receiver_ref(base)
	length := runtime.typed_array_current_length(base)
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	mut kept := []Value{}
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(base, receiver_ref)
		item := runtime.typed_array_callback_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		selected := runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!
		if runtime.throwing {
			return undefined_value()
		}
		if selected.truthy() {
			kept << item
		}
	}
	mut result := runtime.typed_array_species_create(base, kept.len, 'TypedArray.prototype.filter')!
	if runtime.throwing {
		return undefined_value()
	}
	for index, item in kept {
		result = runtime.typed_array_set_current_index(result, index, item)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}
