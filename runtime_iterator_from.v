module veloscript_core

const wrap_for_valid_iterator_prototype_identity = 'WrapForValidIteratorPrototype'

fn (mut runtime Runtime) iterator_from_values(values []Value) !Value {
	if values.len == 0 {
		return error('Iterator.from requires a source')
	}
	source := values[0]
	if source.kind != .str && !iterator_concat_is_object(source) {
		return runtime.throw_type_error('Iterator.from source is not an object')
	}
	record := runtime.iterator_from_flattenable_record(source)!
	if runtime.throwing {
		return undefined_value()
	}
	if iterator_from_returns_existing(record.iterator) {
		return record.iterator
	}
	return runtime.iterator_object_from_direct_record(record)
}

fn (mut runtime Runtime) iterator_from_flattenable_record(source Value) !IteratorDirectRecord {
	method := runtime.object_get_property_value(source, property_key(symbol_iterator_value()))!
	if runtime.throwing {
		return IteratorDirectRecord{}
	}
	if !method.is_nullish() {
		if !is_callable(method) {
			runtime.throw_type_error('Iterator.from iterator method is not callable')
			return IteratorDirectRecord{}
		}
		iterator := runtime.call_callable_value_preserving_this_update(method, [], source)!
		if runtime.throwing {
			return IteratorDirectRecord{}
		}
		return runtime.iterator_direct_record(iterator)
	}
	return runtime.iterator_direct_record(source)
}

fn iterator_from_returns_existing(iterator Value) bool {
	if iterator_object_slot(iterator) or { -1 } >= 0 {
		return true
	}
	if _ := generator_receiver_slot(iterator) {
		return true
	}
	return iterator_inherits_from_builtin_iterator_prototype(iterator)
}

fn iterator_inherits_from_builtin_iterator_prototype(iterator Value) bool {
	if !iterator_concat_is_object(iterator) {
		return false
	}
	mut prototype := object_prototype_value(iterator)
	for _ in 0 .. 32 {
		if prototype.kind == .null {
			return false
		}
		if iterator_prototype_is_reference(prototype) {
			return true
		}
		if !iterator_concat_is_object(prototype) {
			return false
		}
		prototype = object_prototype_value(prototype)
	}
	return false
}

fn wrap_for_valid_iterator_prototype_object() Value {
	mut hidden := iterator_prototype_hidden(iterator_prototype_unbound_slot)
	hidden['return'] = iterator_prototype_method(iterator_return_native,
		iterator_prototype_unbound_slot, 'return', 0)
	hidden[property_key(symbol_to_string_tag_value())] = string_value('Iterator Helper')
	prototype := object_value_with_prototype({}, hidden, builtin_iterator_prototype_reference(),
		'Array Iterator')
	mut tagged := prototype.hidden.clone()
	tagged[object_identity_key] =
		string_value('object:${wrap_for_valid_iterator_prototype_identity}')
	return value_with_own_properties(prototype, prototype.fields, tagged)
}

fn (mut runtime Runtime) iterator_object_from_direct_record(record IteratorDirectRecord) Value {
	slot := runtime.iterator_slots.len
	runtime.iterator_slots << IteratorSlot{
		is_direct:       true
		direct_iterator: record.iterator
		direct_next:     record.next
	}
	return runtime.iterator_object(slot)
}

fn (mut runtime Runtime) direct_iterator_next_step_slot(slot int) !IteratorNextStep {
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
	return IteratorNextStep{
		value: step.value
	}
}

fn (mut runtime Runtime) call_direct_iterator_return_slot(slot int) !Value {
	runtime.validate_iterator_slot(slot)!
	if runtime.iterator_slots[slot].done {
		return iterator_result(undefined_value(), true)
	}
	runtime.iterator_slots[slot].done = true
	return_method := runtime.object_get_property_value(runtime.iterator_slots[slot].direct_iterator,
		'return')!
	if runtime.throwing {
		return undefined_value()
	}
	if return_method.is_nullish() {
		return iterator_result(undefined_value(), true)
	}
	if !is_callable(return_method) {
		return runtime.throw_type_error('Iterator.from return method is not callable')
	}
	result := runtime.call_callable_value_preserving_this_update(return_method, [],
		runtime.iterator_slots[slot].direct_iterator)!
	if runtime.throwing {
		return undefined_value()
	}
	return result
}
