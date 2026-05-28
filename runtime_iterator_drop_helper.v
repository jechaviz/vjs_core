module veloscript_core

fn (mut runtime Runtime) call_iterator_drop_slot(slot int, values []Value) !Value {
	runtime.validate_iterator_slot(slot)!
	return runtime.call_iterator_drop_with_receiver(runtime.iterator_object(slot), values)
}

fn (mut runtime Runtime) call_iterator_drop_with_receiver(receiver Value, values []Value) !Value {
	if !iterator_receiver_is_object(receiver) {
		return runtime.throw_type_error('Iterator.prototype.drop receiver is not an object')
	}
	limit := runtime.iterator_helper_nonnegative_limit(receiver, values, 'drop')!
	if runtime.throwing {
		return undefined_value()
	}
	record := runtime.iterator_direct_record(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_drop_object(record, limit)
}

fn (mut runtime Runtime) iterator_drop_object(record IteratorDirectRecord, limit f64) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		direct_iterator: record.iterator
		direct_next:     record.next
		is_drop:         true
		drop_remaining:  limit
	}
	return runtime.iterator_object(slot)
}

fn (mut runtime Runtime) drop_iterator_next_step_slot(slot int) !IteratorNextStep {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].done {
		return IteratorNextStep{
			done: true
		}
	}
	if runtime.iterator_slots[slot].drop_executing {
		runtime.throw_type_error('Iterator.drop generator is already running')
		return IteratorNextStep{
			done: true
		}
	}
	runtime.iterator_slots[slot].drop_executing = true
	for runtime.iterator_slots[slot].drop_remaining > 0.0 {
		step := runtime.iterator_step_value(IteratorDirectRecord{
			iterator: runtime.iterator_slots[slot].direct_iterator
			next:     runtime.iterator_slots[slot].direct_next
		})!
		runtime.iterator_slots[slot].direct_next = step.next
		if runtime.throwing || step.done {
			runtime.iterator_slots[slot].done = true
			runtime.iterator_slots[slot].drop_executing = false
			return IteratorNextStep{
				done: true
			}
		}
		if is_finite_number(runtime.iterator_slots[slot].drop_remaining) {
			runtime.iterator_slots[slot].drop_remaining--
		}
	}
	step := runtime.iterator_step_value(IteratorDirectRecord{
		iterator: runtime.iterator_slots[slot].direct_iterator
		next:     runtime.iterator_slots[slot].direct_next
	})!
	runtime.iterator_slots[slot].direct_next = step.next
	if runtime.throwing || step.done {
		runtime.iterator_slots[slot].done = true
		runtime.iterator_slots[slot].drop_executing = false
		return IteratorNextStep{
			done: true
		}
	}
	runtime.iterator_slots[slot].drop_executing = false
	return IteratorNextStep{
		value: step.value
	}
}

fn (mut runtime Runtime) drop_iterator_remaining_items(slot int) ![]Value {
	mut items := []Value{}
	for {
		step := runtime.drop_iterator_next_step_slot(slot)!
		if runtime.throwing || step.done {
			return items
		}
		items << step.value
	}
	return items
}

fn (mut runtime Runtime) call_drop_iterator_return_slot(slot int) !Value {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].drop_executing {
		return runtime.throw_type_error('Iterator.drop generator is already running')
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
