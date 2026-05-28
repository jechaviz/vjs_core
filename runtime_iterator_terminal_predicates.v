module veloscript_core

fn (mut runtime Runtime) call_iterator_some_slot(slot int, values []Value) !Value {
	runtime.validate_iterator_slot(slot)!
	return runtime.call_iterator_some_with_receiver(runtime.iterator_object(slot), values)
}

fn (mut runtime Runtime) call_iterator_every_slot(slot int, values []Value) !Value {
	runtime.validate_iterator_slot(slot)!
	return runtime.call_iterator_every_with_receiver(runtime.iterator_object(slot), values)
}

fn (mut runtime Runtime) call_iterator_find_slot(slot int, values []Value) !Value {
	runtime.validate_iterator_slot(slot)!
	return runtime.call_iterator_find_with_receiver(runtime.iterator_object(slot), values)
}

fn (mut runtime Runtime) call_iterator_some_with_receiver(receiver Value, values []Value) !Value {
	return runtime.call_iterator_predicate_terminal(receiver, values, 'some')
}

fn (mut runtime Runtime) call_iterator_every_with_receiver(receiver Value, values []Value) !Value {
	return runtime.call_iterator_predicate_terminal(receiver, values, 'every')
}

fn (mut runtime Runtime) call_iterator_find_with_receiver(receiver Value, values []Value) !Value {
	return runtime.call_iterator_predicate_terminal(receiver, values, 'find')
}

fn (mut runtime Runtime) call_iterator_predicate_terminal(receiver Value, values []Value, method string) !Value {
	if !iterator_receiver_is_object(receiver) {
		return runtime.throw_type_error('Iterator.prototype.${method} receiver is not an object')
	}
	if values.len == 0 || !is_callable(values[0]) {
		runtime.iterator_close_record(IteratorDirectRecord{
			iterator: receiver
		})!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.throw_type_error('Iterator.prototype.${method} callback must be a function')
	}
	record := runtime.iterator_direct_record(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_predicate_terminal_record(record, values[0], method)
}

fn (mut runtime Runtime) iterator_predicate_terminal_record(record IteratorDirectRecord, callback Value, method string) !Value {
	mut current_next := record.next
	mut index := 0
	for {
		step := runtime.iterator_step_value(IteratorDirectRecord{
			iterator: record.iterator
			next:     current_next
		})!
		current_next = step.next
		if runtime.throwing {
			return undefined_value()
		}
		if step.done {
			return iterator_predicate_terminal_exhausted_value(method)
		}
		selected := runtime.call_callable_value_preserving_this_update(callback, [
			step.value,
			number_value(index),
		], undefined_value())!
		if runtime.throwing {
			runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
				iterator: record.iterator
				next:     current_next
			})
			return undefined_value()
		}
		index++
		if iterator_predicate_terminal_should_close(method, selected) {
			runtime.iterator_close_record(IteratorDirectRecord{
				iterator: record.iterator
				next:     current_next
			})!
			if runtime.throwing {
				return undefined_value()
			}
			return iterator_predicate_terminal_selected_value(method, step.value)
		}
	}
	return iterator_predicate_terminal_exhausted_value(method)
}

fn iterator_predicate_terminal_should_close(method string, selected Value) bool {
	return match method {
		'some', 'find' { selected.truthy() }
		'every' { !selected.truthy() }
		else { false }
	}
}

fn iterator_predicate_terminal_selected_value(method string, value Value) Value {
	return match method {
		'some' { bool_value(true) }
		'every' { bool_value(false) }
		'find' { value }
		else { undefined_value() }
	}
}

fn iterator_predicate_terminal_exhausted_value(method string) Value {
	return match method {
		'some' { bool_value(false) }
		'every' { bool_value(true) }
		else { undefined_value() }
	}
}
