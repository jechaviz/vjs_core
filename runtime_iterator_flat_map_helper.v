module veloscript_core

fn (mut runtime Runtime) call_iterator_flat_map_slot(slot int, values []Value) !Value {
	runtime.validate_iterator_slot(slot)!
	return runtime.call_iterator_flat_map_with_receiver(runtime.iterator_object(slot), values)
}

fn (mut runtime Runtime) call_iterator_flat_map_with_receiver(receiver Value, values []Value) !Value {
	if !iterator_receiver_is_object(receiver) {
		return runtime.throw_type_error('Iterator.prototype.flatMap receiver is not an object')
	}
	if values.len == 0 || !is_callable(values[0]) {
		runtime.iterator_close_record(IteratorDirectRecord{
			iterator: receiver
		})!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.throw_type_error('Iterator.prototype.flatMap callback must be a function')
	}
	record := runtime.iterator_direct_record(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_flat_map_object(record, values[0])
}

fn (mut runtime Runtime) iterator_flat_map_object(record IteratorDirectRecord, callback Value) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		direct_iterator:         record.iterator
		direct_next:             record.next
		is_flat_map:             true
		flat_map_callback:       callback
		flat_map_inner_iterator: undefined_value()
		flat_map_inner_next:     undefined_value()
	}
	return runtime.iterator_object(slot)
}

fn (mut runtime Runtime) flat_map_iterator_next_step_slot(slot int) !IteratorNextStep {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].done {
		return IteratorNextStep{
			done: true
		}
	}
	if runtime.iterator_slots[slot].flat_map_executing {
		runtime.throw_type_error('Iterator.flatMap generator is already running')
		return IteratorNextStep{
			done: true
		}
	}
	runtime.iterator_slots[slot].flat_map_executing = true
	step := runtime.flat_map_iterator_next_step_active(slot)!
	runtime.iterator_slots[slot].flat_map_executing = false
	return step
}

fn (mut runtime Runtime) flat_map_iterator_next_step_active(slot int) !IteratorNextStep {
	for {
		if runtime.iterator_slots[slot].flat_map_inner_active {
			step := runtime.iterator_step_value(IteratorDirectRecord{
				iterator: runtime.iterator_slots[slot].flat_map_inner_iterator
				next:     runtime.iterator_slots[slot].flat_map_inner_next
			})!
			runtime.iterator_slots[slot].flat_map_inner_next = step.next
			if runtime.throwing {
				runtime.iterator_slots[slot].done = true
				runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
					iterator: runtime.iterator_slots[slot].direct_iterator
					next:     runtime.iterator_slots[slot].direct_next
				})
				return IteratorNextStep{
					done: true
				}
			}
			if step.done {
				runtime.flat_map_clear_inner(slot)
				runtime.iterator_slots[slot].flat_map_index++
				continue
			}
			return IteratorNextStep{
				value: step.value
			}
		}
		step := runtime.iterator_step_value(IteratorDirectRecord{
			iterator: runtime.iterator_slots[slot].direct_iterator
			next:     runtime.iterator_slots[slot].direct_next
		})!
		runtime.iterator_slots[slot].direct_next = step.next
		if runtime.throwing || step.done {
			runtime.iterator_slots[slot].done = true
			return IteratorNextStep{
				done: true
			}
		}
		index := runtime.iterator_slots[slot].flat_map_index
		mapped := runtime.call_callable_value_preserving_this_update(runtime.iterator_slots[slot].flat_map_callback, [
			step.value,
			number_value(index),
		], undefined_value())!
		if runtime.throwing {
			runtime.iterator_slots[slot].done = true
			runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
				iterator: runtime.iterator_slots[slot].direct_iterator
				next:     runtime.iterator_slots[slot].direct_next
			})
			return IteratorNextStep{
				done: true
			}
		}
		inner := runtime.iterator_get_flattenable(mapped)!
		if runtime.throwing {
			runtime.iterator_slots[slot].done = true
			runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
				iterator: runtime.iterator_slots[slot].direct_iterator
				next:     runtime.iterator_slots[slot].direct_next
			})
			return IteratorNextStep{
				done: true
			}
		}
		runtime.iterator_slots[slot].flat_map_inner_iterator = inner.iterator
		runtime.iterator_slots[slot].flat_map_inner_next = inner.next
		runtime.iterator_slots[slot].flat_map_inner_active = true
	}
	return IteratorNextStep{
		done: true
	}
}

fn (mut runtime Runtime) flat_map_iterator_remaining_items(slot int) ![]Value {
	mut items := []Value{}
	for {
		step := runtime.flat_map_iterator_next_step_slot(slot)!
		if runtime.throwing || step.done {
			return items
		}
		items << step.value
	}
	return items
}

fn (mut runtime Runtime) call_flat_map_iterator_return_slot(slot int) !Value {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].flat_map_executing {
		return runtime.throw_type_error('Iterator.flatMap generator is already running')
	}
	if runtime.iterator_slots[slot].done {
		return iterator_result(undefined_value(), true)
	}
	runtime.iterator_slots[slot].done = true
	if runtime.iterator_slots[slot].flat_map_inner_active {
		runtime.iterator_close_record(IteratorDirectRecord{
			iterator: runtime.iterator_slots[slot].flat_map_inner_iterator
			next:     runtime.iterator_slots[slot].flat_map_inner_next
		})!
		runtime.flat_map_clear_inner(slot)
		if runtime.throwing {
			runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
				iterator: runtime.iterator_slots[slot].direct_iterator
				next:     runtime.iterator_slots[slot].direct_next
			})
			return undefined_value()
		}
	}
	runtime.iterator_close_record(IteratorDirectRecord{
		iterator: runtime.iterator_slots[slot].direct_iterator
		next:     runtime.iterator_slots[slot].direct_next
	})!
	if runtime.throwing {
		return undefined_value()
	}
	return iterator_result(undefined_value(), true)
}

fn (mut runtime Runtime) flat_map_clear_inner(slot int) {
	runtime.iterator_slots[slot].flat_map_inner_active = false
	runtime.iterator_slots[slot].flat_map_inner_iterator = undefined_value()
	runtime.iterator_slots[slot].flat_map_inner_next = undefined_value()
}
