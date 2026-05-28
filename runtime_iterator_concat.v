module veloscript_core

fn (mut runtime Runtime) iterator_concat_values(values []Value) !Value {
	mut iterables := []IteratorConcatIterable{cap: values.len}
	for item in values {
		if !iterator_concat_is_object(item) {
			return runtime.throw_type_error('Iterator.concat item is not an object')
		}
		method := runtime.object_get_property_value(item, property_key(symbol_iterator_value()))!
		if runtime.throwing {
			return undefined_value()
		}
		if method.is_nullish() {
			return runtime.throw_type_error('Iterator.concat item is not iterable')
		}
		if !is_callable(method) {
			return runtime.throw_type_error('Iterator.concat iterator method is not callable')
		}
		iterables << IteratorConcatIterable{
			iterable:    item
			open_method: method
		}
	}
	return runtime.iterator_concat_object(iterables)
}

fn iterator_concat_is_object(value Value) bool {
	return value.kind in [.object, .array, .func, .native_func, .set, .map, .promise, .proxy, .date,
		.regexp]
}

fn (mut runtime Runtime) iterator_concat_object(iterables []IteratorConcatIterable) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		is_concat:           true
		concat_iterables:    iterables.clone()
		concat_current:      undefined_value()
		concat_current_next: undefined_value()
	}
	return runtime.iterator_object(slot)
}

fn (mut runtime Runtime) concat_iterator_next_step_slot(slot int) !IteratorNextStep {
	if runtime.iterator_slots[slot].concat_executing {
		runtime.throw_type_error('Iterator.concat generator is already running')
		return IteratorNextStep{
			done: true
		}
	}
	runtime.iterator_slots[slot].concat_started = true
	runtime.iterator_slots[slot].concat_executing = true
	for {
		if !runtime.iterator_slots[slot].concat_active {
			if !runtime.concat_iterator_open_next(slot)! {
				runtime.iterator_slots[slot].done = true
				runtime.iterator_slots[slot].concat_executing = false
				return IteratorNextStep{
					done: true
				}
			}
		}
		step := runtime.concat_iterator_step_current(slot)!
		if runtime.throwing {
			runtime.iterator_slots[slot].done = true
			runtime.iterator_slots[slot].concat_executing = false
			return IteratorNextStep{
				done: true
			}
		}
		if step.done {
			runtime.iterator_slots[slot].concat_active = false
			runtime.iterator_slots[slot].concat_current = undefined_value()
			runtime.iterator_slots[slot].concat_current_next = undefined_value()
			runtime.iterator_slots[slot].concat_index++
			continue
		}
		runtime.iterator_slots[slot].concat_executing = false
		return step
	}
	return IteratorNextStep{
		done: true
	}
}

fn (mut runtime Runtime) concat_iterator_open_next(slot int) !bool {
	if runtime.iterator_slots[slot].concat_index >= runtime.iterator_slots[slot].concat_iterables.len {
		return false
	}
	record := runtime.iterator_slots[slot].concat_iterables[runtime.iterator_slots[slot].concat_index]
	iterator := runtime.call_callable_value_preserving_this_update(record.open_method, [],
		record.iterable)!
	if runtime.throwing {
		return false
	}
	if !iterator_concat_is_object(iterator) {
		runtime.throw_type_error('Iterator.concat iterator is not an object')
		return false
	}
	next := runtime.object_get_property_value(iterator, 'next')!
	if runtime.throwing {
		return false
	}
	if !is_callable(next) {
		runtime.throw_type_error('Iterator.concat iterator next method is not callable')
		return false
	}
	runtime.iterator_slots[slot].concat_current = iterator
	runtime.iterator_slots[slot].concat_current_next = next
	runtime.iterator_slots[slot].concat_active = true
	return true
}

fn (mut runtime Runtime) concat_iterator_step_current(slot int) !IteratorNextStep {
	result, updated_iterator := runtime.call_callable_value_with_this_result(runtime.iterator_slots[slot].concat_current_next,
		[], runtime.iterator_slots[slot].concat_current)!
	runtime.iterator_slots[slot].concat_current = updated_iterator
	if runtime.throwing {
		return IteratorNextStep{
			done: true
		}
	}
	if !iterator_concat_is_object(result) {
		runtime.throw_type_error('Iterator.concat next result is not an object')
		return IteratorNextStep{
			done: true
		}
	}
	done := runtime.object_get_property_value(result, 'done')!
	if runtime.throwing || done.truthy() {
		return IteratorNextStep{
			done: true
		}
	}
	value := runtime.object_get_property_value(result, 'value')!
	if runtime.throwing {
		return IteratorNextStep{
			done: true
		}
	}
	return IteratorNextStep{
		value: value
	}
}

fn (mut runtime Runtime) call_iterator_return(func Value) !Value {
	return runtime.call_iterator_return_slot(int(func.number))
}

fn (mut runtime Runtime) call_iterator_return_with_receiver(func Value, receiver Value) !Value {
	slot_value := receiver.hidden[iterator_slot_key] or {
		return runtime.throw_type_error('Iterator.prototype.return receiver is not an iterator')
	}
	func_slot := int(func.number)
	if slot_value.kind != .number
		|| (func_slot != iterator_prototype_unbound_slot && int(slot_value.number) != func_slot) {
		return runtime.throw_type_error('Iterator.prototype.return receiver is not an iterator')
	}
	return runtime.call_iterator_return_slot(int(slot_value.number))
}

fn (mut runtime Runtime) call_iterator_return_slot(slot int) !Value {
	runtime.validate_iterator_slot(slot)!
	if !runtime.iterator_slots[slot].is_concat {
		if runtime.iterator_slots[slot].is_direct {
			return runtime.call_direct_iterator_return_slot(slot)
		}
		if runtime.iterator_slots[slot].is_zip {
			return runtime.call_zip_iterator_return_slot(slot)
		}
		if runtime.iterator_slots[slot].is_map {
			return runtime.call_map_iterator_return_slot(slot)
		}
		if runtime.iterator_slots[slot].is_filter {
			return runtime.call_filter_iterator_return_slot(slot)
		}
		if runtime.iterator_slots[slot].is_take {
			return runtime.call_take_iterator_return_slot(slot)
		}
		if runtime.iterator_slots[slot].is_drop {
			return runtime.call_drop_iterator_return_slot(slot)
		}
		if runtime.iterator_slots[slot].is_flat_map {
			return runtime.call_flat_map_iterator_return_slot(slot)
		}
		runtime.iterator_slots[slot].done = true
		return iterator_result(undefined_value(), true)
	}
	if runtime.iterator_slots[slot].concat_executing {
		return runtime.throw_type_error('Iterator.concat generator is already running')
	}
	if runtime.iterator_slots[slot].done {
		return iterator_result(undefined_value(), true)
	}
	if !runtime.iterator_slots[slot].concat_started {
		runtime.iterator_slots[slot].done = true
		return iterator_result(undefined_value(), true)
	}
	if runtime.iterator_slots[slot].concat_active {
		runtime.iterator_slots[slot].concat_executing = true
		result := runtime.concat_iterator_close_current(slot)!
		runtime.iterator_slots[slot].concat_executing = false
		if runtime.throwing {
			runtime.iterator_slots[slot].done = true
			return undefined_value()
		}
		if !result {
			runtime.iterator_slots[slot].done = true
			return undefined_value()
		}
	}
	runtime.iterator_slots[slot].done = true
	runtime.iterator_slots[slot].concat_active = false
	return iterator_result(undefined_value(), true)
}

fn (mut runtime Runtime) concat_iterator_close_current(slot int) !bool {
	return_method := runtime.object_get_property_value(runtime.iterator_slots[slot].concat_current,
		'return')!
	if runtime.throwing {
		return false
	}
	if return_method.is_nullish() {
		return true
	}
	if !is_callable(return_method) {
		runtime.throw_type_error('Iterator.concat return method is not callable')
		return false
	}
	result := runtime.call_callable_value_preserving_this_update(return_method, [],
		runtime.iterator_slots[slot].concat_current)!
	if runtime.throwing {
		return false
	}
	if !iterator_concat_is_object(result) {
		runtime.throw_type_error('Iterator.concat return result is not an object')
		return false
	}
	return true
}

fn (mut runtime Runtime) concat_iterator_remaining_items(slot int) ![]Value {
	mut items := []Value{}
	for {
		step := runtime.concat_iterator_next_step_slot(slot)!
		if runtime.throwing || step.done {
			return items
		}
		items << step.value
	}
	return items
}
