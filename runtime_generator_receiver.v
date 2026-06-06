module veloscript_core

const generator_slot_key = '__veloscript_generator_slot__'

fn generator_object_with_prototype(slot int, prototype Value) Value {
	mut hidden := {
		generator_slot_key: number_value(slot)
		'next':             native_function_value(generator_next_native, slot)
		'return':           native_function_value(generator_return_native, slot)
		'throw':            native_function_value(generator_throw_native, slot)
	}
	hidden[property_key(symbol_iterator_value())] =
		native_function_value(generator_iterator_native, slot)
	parent := if is_object_like_prototype(prototype) {
		prototype
	} else {
		builtin_generator_prototype_object()
	}
	return object_value_with_prototype({}, hidden, parent, 'Generator')
}

fn (mut runtime Runtime) call_generator_native_with_receiver(func Value, receiver Value, args []Value) !Value {
	slot_index := if int(func.number) >= 0 {
		int(func.number)
	} else {
		generator_receiver_slot(receiver) or {
			return runtime.throw_type_error('Generator.prototype.${generator_native_method_name(func.text)} receiver is not a generator')
		}
	}
	return runtime.call_generator_native_slot(func.text, slot_index, args)
}

fn generator_receiver_slot(receiver Value) ?int {
	slot := receiver.hidden[generator_slot_key] or { return none }
	if slot.kind != .number {
		return none
	}
	return int(slot.number)
}

fn (mut runtime Runtime) call_generator_native_slot(native_name string, slot_index int, args []Value) !Value {
	if slot_index < 0 || slot_index >= runtime.generator_slots.len {
		return error('invalid generator slot')
	}
	if native_name == generator_iterator_native {
		return generator_object(slot_index)
	}
	mut slot := runtime.generator_slots[slot_index]
	if slot.executing {
		slot.done = true
		slot.executing = false
		runtime.generator_slots[slot_index] = slot
		return runtime.throw_type_error('Generator is already executing')
	}
	slot.executing = true
	runtime.generator_slots[slot_index] = slot
	result := runtime.call_generator_native_slot_unchecked(native_name, mut slot, args) or {
		slot.executing = false
		runtime.generator_slots[slot_index] = slot
		return err
	}
	slot.executing = false
	runtime.generator_slots[slot_index] = slot
	runtime.clear_last_call_this_update()
	return result
}

fn (mut runtime Runtime) call_generator_native_slot_unchecked(native_name string, mut slot GeneratorSlot, args []Value) !Value {
	if native_name == generator_return_native {
		return runtime.return_generator_slot(mut slot, args)!
	}
	if native_name == generator_throw_native {
		return runtime.throw_generator_slot(mut slot, args)!
	}
	return runtime.resume_generator_slot(mut slot, args)!
}

fn generator_native_method_name(native_name string) string {
	return match native_name {
		generator_next_native { 'next' }
		generator_return_native { 'return' }
		generator_throw_native { 'throw' }
		else { 'method' }
	}
}
