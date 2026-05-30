module veloscript_core

struct TypedArrayFindOutcome {
	value   Value
	index   int
	matched bool
}

fn (mut runtime Runtime) typed_array_every(base Value, args []Expr) !Value {
	return runtime.typed_array_every_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_every_values(base Value, values []Value) !Value {
	return runtime.typed_array_callback_terminal_values(base, values, 'every')
}

fn (mut runtime Runtime) typed_array_some(base Value, args []Expr) !Value {
	return runtime.typed_array_some_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_some_values(base Value, values []Value) !Value {
	return runtime.typed_array_callback_terminal_values(base, values, 'some')
}

fn (mut runtime Runtime) typed_array_for_each(base Value, args []Expr) !Value {
	return runtime.typed_array_for_each_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_for_each_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.forEach')!
	if runtime.throwing {
		return undefined_value()
	}
	receiver_ref := runtime.array_callback_receiver_ref(base)
	length := runtime.typed_array_current_length(base)
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(base, receiver_ref)
		item := runtime.typed_array_callback_index_value(current_receiver, index)!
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

fn (mut runtime Runtime) typed_array_find(base Value, args []Expr) !Value {
	return runtime.typed_array_find_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_find_values(base Value, values []Value) !Value {
	outcome := runtime.typed_array_find_outcome(base, values, 'find', false)!
	if outcome.matched {
		return outcome.value
	}
	return undefined_value()
}

fn (mut runtime Runtime) typed_array_find_index(base Value, args []Expr) !Value {
	return runtime.typed_array_find_index_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_find_index_values(base Value, values []Value) !Value {
	outcome := runtime.typed_array_find_outcome(base, values, 'findIndex', false)!
	if outcome.matched {
		return number_value(outcome.index)
	}
	return number_value(-1)
}

fn (mut runtime Runtime) typed_array_find_last(base Value, args []Expr) !Value {
	return runtime.typed_array_find_last_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_find_last_values(base Value, values []Value) !Value {
	outcome := runtime.typed_array_find_outcome(base, values, 'findLast', true)!
	if outcome.matched {
		return outcome.value
	}
	return undefined_value()
}

fn (mut runtime Runtime) typed_array_find_last_index(base Value, args []Expr) !Value {
	return runtime.typed_array_find_last_index_values(base, runtime.eval_argument_values(args)!)
}

fn (mut runtime Runtime) typed_array_find_last_index_values(base Value, values []Value) !Value {
	outcome := runtime.typed_array_find_outcome(base, values, 'findLastIndex', true)!
	if outcome.matched {
		return number_value(outcome.index)
	}
	return number_value(-1)
}

fn (mut runtime Runtime) typed_array_find_outcome(base Value, values []Value, method string, reverse bool) !TypedArrayFindOutcome {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.${method}')!
	if runtime.throwing {
		return TypedArrayFindOutcome{}
	}
	receiver_ref := runtime.array_callback_receiver_ref(base)
	length := runtime.typed_array_current_length(base)
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return TypedArrayFindOutcome{}
	}
	if reverse {
		mut index := length - 1
		for index >= 0 {
			outcome := runtime.typed_array_find_outcome_at(base, receiver_ref, callback, this_arg,
				index)!
			if runtime.throwing || outcome.matched {
				return outcome
			}
			if index == 0 {
				break
			}
			index--
		}
		return TypedArrayFindOutcome{}
	}
	for index in 0 .. length {
		outcome := runtime.typed_array_find_outcome_at(base, receiver_ref, callback, this_arg,
			index)!
		if runtime.throwing || outcome.matched {
			return outcome
		}
	}
	return TypedArrayFindOutcome{}
}

fn (mut runtime Runtime) typed_array_find_outcome_at(base Value, receiver_ref string, callback Value, this_arg Value, index int) !TypedArrayFindOutcome {
	current_receiver := runtime.array_callback_live_receiver(base, receiver_ref)
	item := runtime.typed_array_callback_index_value(current_receiver, index)!
	if runtime.throwing {
		return TypedArrayFindOutcome{}
	}
	if runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!.truthy() {
		return TypedArrayFindOutcome{
			value:   item
			index:   index
			matched: true
		}
	}
	return TypedArrayFindOutcome{}
}

fn (mut runtime Runtime) typed_array_callback_terminal_values(base Value, values []Value, mode string) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.${mode}')!
	if runtime.throwing {
		return undefined_value()
	}
	receiver_ref := runtime.array_callback_receiver_ref(base)
	length := runtime.typed_array_current_length(base)
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(base, receiver_ref)
		item := runtime.typed_array_callback_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		callback_result := runtime.call_array_callback(callback, this_arg, item, index,
			current_receiver)!
		if mode == 'some' && callback_result.truthy() {
			return bool_value(true)
		}
		if mode == 'every' && !callback_result.truthy() {
			return bool_value(false)
		}
	}
	return bool_value(mode == 'every')
}

fn (mut runtime Runtime) typed_array_callback_index_value(view Value, index int) !Value {
	if index < 0 {
		return undefined_value()
	}
	buffer := runtime.typed_array_backing_buffer(view) or {
		return typed_array_index_value(view, index)
	}
	if runtime.array_buffer_is_detached(buffer) {
		return undefined_value()
	}
	if object_property_lookup(view, 'fixedLength').truthy() {
		byte_end := typed_array_byte_offset_value(view) +
			array_logical_length(view) * typed_array_bytes(view.text)
		if byte_end > buffer.items.len {
			return undefined_value()
		}
	}
	byte_index := typed_array_byte_offset_value(view) + index * typed_array_bytes(view.text)
	byte_count := typed_array_bytes(view.text)
	if byte_index < 0 || byte_index + byte_count > buffer.items.len {
		return undefined_value()
	}
	if stored := buffer.hidden[typed_array_buffer_materialized_key(view.text, byte_index)] {
		return stored
	}
	return typed_array_element(view.text, buffer.items[byte_index])!
}
