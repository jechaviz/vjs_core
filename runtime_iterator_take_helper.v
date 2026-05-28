module veloscript_core

import math

fn (mut runtime Runtime) call_iterator_take_slot(slot int, values []Value) !Value {
	runtime.validate_iterator_slot(slot)!
	return runtime.call_iterator_take_with_receiver(runtime.iterator_object(slot), values)
}

fn (mut runtime Runtime) call_iterator_take_with_receiver(receiver Value, values []Value) !Value {
	if !iterator_receiver_is_object(receiver) {
		return runtime.throw_type_error('Iterator.prototype.take receiver is not an object')
	}
	limit := runtime.iterator_helper_nonnegative_limit(receiver, values, 'take')!
	if runtime.throwing {
		return undefined_value()
	}
	record := runtime.iterator_direct_record(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.iterator_take_object(record, limit)
}

fn (mut runtime Runtime) iterator_helper_nonnegative_limit(receiver Value, values []Value, method string) !f64 {
	limit_value := if values.len > 0 { values[0] } else { undefined_value() }
	number := runtime.to_number_value(limit_value)!
	if runtime.throwing {
		runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
			iterator: receiver
		})
		return 0.0
	}
	if is_nan_number(number) {
		runtime.throw_js_error('RangeError', 'Iterator.prototype.${method} limit out of range')
		runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
			iterator: receiver
		})
		return 0.0
	}
	integer := iterator_helper_to_integer_or_infinity(number)
	if integer < 0.0 {
		runtime.throw_js_error('RangeError', 'Iterator.prototype.${method} limit out of range')
		runtime.iterator_close_record_preserving_throw(IteratorDirectRecord{
			iterator: receiver
		})
		return 0.0
	}
	return integer
}

fn iterator_helper_to_integer_or_infinity(number f64) f64 {
	if number == 0.0 || !is_finite_number(number) {
		return number
	}
	if number < 0.0 {
		return math.ceil(number)
	}
	return math.floor(number)
}

fn (mut runtime Runtime) iterator_take_object(record IteratorDirectRecord, limit f64) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		direct_iterator: record.iterator
		direct_next:     record.next
		is_take:         true
		take_remaining:  limit
	}
	return runtime.iterator_object(slot)
}

fn (mut runtime Runtime) take_iterator_next_step_slot(slot int) !IteratorNextStep {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].done {
		return IteratorNextStep{
			done: true
		}
	}
	if runtime.iterator_slots[slot].take_executing {
		runtime.throw_type_error('Iterator.take generator is already running')
		return IteratorNextStep{
			done: true
		}
	}
	runtime.iterator_slots[slot].take_executing = true
	if runtime.iterator_slots[slot].take_remaining <= 0.0 {
		runtime.iterator_slots[slot].done = true
		runtime.iterator_close_record(IteratorDirectRecord{
			iterator: runtime.iterator_slots[slot].direct_iterator
			next:     runtime.iterator_slots[slot].direct_next
		})!
		runtime.iterator_slots[slot].take_executing = false
		return IteratorNextStep{
			done: true
		}
	}
	step := runtime.iterator_step_value(IteratorDirectRecord{
		iterator: runtime.iterator_slots[slot].direct_iterator
		next:     runtime.iterator_slots[slot].direct_next
	})!
	runtime.iterator_slots[slot].direct_next = step.next
	if runtime.throwing || step.done {
		runtime.iterator_slots[slot].done = true
		runtime.iterator_slots[slot].take_executing = false
		return IteratorNextStep{
			done: true
		}
	}
	if is_finite_number(runtime.iterator_slots[slot].take_remaining) {
		runtime.iterator_slots[slot].take_remaining--
	}
	runtime.iterator_slots[slot].take_executing = false
	return IteratorNextStep{
		value: step.value
	}
}

fn (mut runtime Runtime) take_iterator_remaining_items(slot int) ![]Value {
	mut items := []Value{}
	for {
		step := runtime.take_iterator_next_step_slot(slot)!
		if runtime.throwing || step.done {
			return items
		}
		items << step.value
	}
	return items
}

fn (mut runtime Runtime) call_take_iterator_return_slot(slot int) !Value {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].take_executing {
		return runtime.throw_type_error('Iterator.take generator is already running')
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
