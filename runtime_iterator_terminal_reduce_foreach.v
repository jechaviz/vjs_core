module veloscript_core

fn (mut runtime Runtime) call_iterator_reduce_slot(slot int, values []Value) !Value {
	runtime.validate_iterator_slot(slot)!
	return runtime.call_iterator_reduce_with_receiver(runtime.iterator_object(slot), values)
}

fn (mut runtime Runtime) call_iterator_for_each_slot(slot int, values []Value) !Value {
	runtime.validate_iterator_slot(slot)!
	return runtime.call_iterator_for_each_with_receiver(runtime.iterator_object(slot), values)
}

fn (mut runtime Runtime) call_iterator_reduce_with_receiver(receiver Value, values []Value) !Value {
	if !iterator_receiver_is_object(receiver) {
		return runtime.throw_type_error('Iterator.prototype.reduce receiver is not an object')
	}
	if values.len == 0 || !is_callable(values[0]) {
		runtime.iterator_close_record(IteratorDirectRecord{
			iterator: receiver
		})!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.throw_type_error('Iterator.prototype.reduce callback must be a function')
	}
	record := runtime.iterator_direct_record(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_reduce_record(record, values)
}

fn (mut runtime Runtime) call_iterator_for_each_with_receiver(receiver Value, values []Value) !Value {
	if !iterator_receiver_is_object(receiver) {
		return runtime.throw_type_error('Iterator.prototype.forEach receiver is not an object')
	}
	if values.len == 0 || !is_callable(values[0]) {
		runtime.iterator_close_record(IteratorDirectRecord{
			iterator: receiver
		})!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.throw_type_error('Iterator.prototype.forEach callback must be a function')
	}
	record := runtime.iterator_direct_record(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_for_each_record(record, values[0])
}

fn (mut runtime Runtime) iterator_reduce_record(record IteratorDirectRecord, values []Value) !Value {
	callback := values[0]
	mut current_next := record.next
	mut index := 0
	mut acc := if values.len > 1 {
		values[1]
	} else {
		first := runtime.iterator_step_value(IteratorDirectRecord{
			iterator: record.iterator
			next:     current_next
		})!
		current_next = first.next
		if runtime.throwing {
			return undefined_value()
		}
		if first.done {
			return runtime.throw_type_error('Iterator.prototype.reduce of empty iterator with no initial value')
		}
		index = 1
		first.value
	}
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
			return acc
		}
		acc = runtime.call_callable_value_preserving_this_update(callback, [
			acc,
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
	}
	return acc
}

fn (mut runtime Runtime) iterator_for_each_record(record IteratorDirectRecord, callback Value) !Value {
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
			return undefined_value()
		}
		runtime.call_callable_value_preserving_this_update(callback, [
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
	}
	return undefined_value()
}
