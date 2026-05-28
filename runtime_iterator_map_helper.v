module veloscript_core

fn (mut runtime Runtime) call_iterator_map_slot(slot int, values []Value) !Value {
	runtime.validate_iterator_slot(slot)!
	return runtime.call_iterator_map_with_receiver(runtime.iterator_object(slot), values)
}

fn (mut runtime Runtime) call_iterator_map_with_receiver(receiver Value, values []Value) !Value {
	if !iterator_receiver_is_object(receiver) {
		return runtime.throw_type_error('Iterator.prototype.map receiver is not an object')
	}
	if values.len == 0 || !is_callable(values[0]) {
		runtime.iterator_close_record(IteratorDirectRecord{
			iterator: receiver
		})!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.throw_type_error('Iterator.prototype.map callback must be a function')
	}
	record := runtime.iterator_direct_record(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_map_object(record, values[0])
}

fn (mut runtime Runtime) iterator_map_object(record IteratorDirectRecord, callback Value) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		direct_iterator: record.iterator
		direct_next:     record.next
		is_map:          true
		map_callback:    callback
	}
	return runtime.iterator_object(slot)
}

fn (mut runtime Runtime) map_iterator_next_step_slot(slot int) !IteratorNextStep {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].done {
		return IteratorNextStep{
			done: true
		}
	}
	if runtime.iterator_slots[slot].map_executing {
		runtime.throw_type_error('Iterator.map generator is already running')
		return IteratorNextStep{
			done: true
		}
	}
	runtime.iterator_slots[slot].map_executing = true
	step := runtime.iterator_step_value(IteratorDirectRecord{
		iterator: runtime.iterator_slots[slot].direct_iterator
		next:     runtime.iterator_slots[slot].direct_next
	})!
	runtime.iterator_slots[slot].direct_next = step.next
	if runtime.throwing || step.done {
		runtime.iterator_slots[slot].done = true
		runtime.iterator_slots[slot].map_executing = false
		return IteratorNextStep{
			done: true
		}
	}
	index := runtime.iterator_slots[slot].map_index
	mapped := runtime.call_callable_value_preserving_this_update(runtime.iterator_slots[slot].map_callback, [
		step.value,
		number_value(index),
	], undefined_value())!
	if runtime.throwing {
		runtime.iterator_slots[slot].done = true
		runtime.iterator_slots[slot].map_executing = false
		runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
			iterator: runtime.iterator_slots[slot].direct_iterator
			next:     runtime.iterator_slots[slot].direct_next
		})
		return IteratorNextStep{
			done: true
		}
	}
	runtime.iterator_slots[slot].map_index++
	runtime.iterator_slots[slot].map_executing = false
	return IteratorNextStep{
		value: mapped
	}
}

fn (mut runtime Runtime) map_iterator_remaining_items(slot int) ![]Value {
	mut items := []Value{}
	for {
		step := runtime.map_iterator_next_step_slot(slot)!
		if runtime.throwing || step.done {
			return items
		}
		items << step.value
	}
	return items
}

fn (mut runtime Runtime) call_map_iterator_return_slot(slot int) !Value {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].map_executing {
		return runtime.throw_type_error('Iterator.map generator is already running')
	}
	if runtime.iterator_slots[slot].done {
		return iterator_result(undefined_value(), true)
	}
	runtime.iterator_slots[slot].done = true
	runtime.iterator_close_record(IteratorDirectRecord{
		iterator: runtime.iterator_slots[slot].direct_iterator
		next:     runtime.iterator_slots[slot].direct_next
	})!
	if runtime.throwing {
		return undefined_value()
	}
	return iterator_result(undefined_value(), true)
}
