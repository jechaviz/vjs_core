module veloscript_core

fn (mut runtime Runtime) typed_array_reduce(base Value, args []Expr) !Value {
	return runtime.typed_array_reduce_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_reduce_values(base Value, values []Value) !Value {
	return runtime.typed_array_reduce_direction_values(base, values, 'reduce', false)
}

fn (mut runtime Runtime) typed_array_reduce_right(base Value, args []Expr) !Value {
	return runtime.typed_array_reduce_right_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_reduce_right_values(base Value, values []Value) !Value {
	return runtime.typed_array_reduce_direction_values(base, values, 'reduceRight', true)
}

fn (mut runtime Runtime) typed_array_reduce_direction_values(base Value, values []Value, method string, reverse bool) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.${method}')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	if values.len == 0 || !is_callable(values[0]) {
		return runtime.throw_type_error('TypedArray.prototype.${method} callback must be a function')
	}
	receiver_ref := runtime.array_callback_receiver_ref(base)
	if length == 0 && values.len < 2 {
		return runtime.throw_type_error('Reduce of empty typed array with no initial value')
	}
	mut index := if reverse { length - 1 } else { 0 }
	mut acc := if values.len > 1 {
		values[1]
	} else if reverse {
		seed := runtime.typed_array_reduce_index_value(base, receiver_ref, index)!
		index--
		seed
	} else {
		seed := runtime.typed_array_reduce_index_value(base, receiver_ref, index)!
		index++
		seed
	}
	for typed_array_reduce_index_in_range(index, length, reverse) {
		current_receiver := runtime.array_callback_live_receiver(base, receiver_ref)
		item := runtime.typed_array_callback_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		acc = runtime.call_array_reduce_callback(values[0], acc, item, index, current_receiver)!
		if runtime.throwing {
			return undefined_value()
		}
		if reverse {
			index--
		} else {
			index++
		}
	}
	return acc
}

fn (mut runtime Runtime) typed_array_reduce_index_value(base Value, receiver_ref string, index int) !Value {
	current_receiver := runtime.array_callback_live_receiver(base, receiver_ref)
	return runtime.typed_array_callback_index_value(current_receiver, index)
}

fn typed_array_reduce_index_in_range(index int, length int, reverse bool) bool {
	if reverse {
		return index >= 0 && length > 0
	}
	return index < length
}
