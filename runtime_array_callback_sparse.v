module veloscript_core

fn (mut runtime Runtime) array_filter_sparse_values(receiver Value, receiver_ref string, callback Value, this_arg Value, length_number f64) !Value {
	mut filtered := []Value{cap: runtime_array_result_initial_capacity_from_number(length_number)}
	mut previous := -1
	for {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		index := array_like_sparse_next_index(current_receiver, previous, length_number) or {
			break
		}
		previous = index
		if !runtime.array_like_has_property(current_receiver, index.str()) {
			continue
		}
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!.truthy() {
			filtered << item
		}
	}
	return runtime.array_filter_result(receiver, filtered)
}

fn (mut runtime Runtime) array_for_each_sparse_values(receiver Value, receiver_ref string, callback Value, this_arg Value, length_number f64) !Value {
	mut previous := -1
	for {
		current_receiver := runtime.array_callback_live_receiver(receiver, receiver_ref)
		index := array_like_sparse_next_index(current_receiver, previous, length_number) or {
			break
		}
		previous = index
		if !runtime.array_like_has_property(current_receiver, index.str()) {
			continue
		}
		item := runtime.array_like_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return undefined_value()
}

fn (mut runtime Runtime) array_every_sparse_values(receiver Value, callback Value, this_arg Value, length_number f64) !Value {
	for index in array_like_sparse_indices(receiver, length_number) {
		item := runtime.array_like_index_value(receiver, index)!
		if !runtime.call_array_callback(callback, this_arg, item, index, receiver)!.truthy() {
			return bool_value(false)
		}
	}
	return bool_value(true)
}

fn (mut runtime Runtime) array_some_sparse_values(receiver Value, callback Value, this_arg Value, length_number f64) !Value {
	for index in array_like_sparse_indices(receiver, length_number) {
		item := runtime.array_like_index_value(receiver, index)!
		if runtime.call_array_callback(callback, this_arg, item, index, receiver)!.truthy() {
			return bool_value(true)
		}
	}
	return bool_value(false)
}
