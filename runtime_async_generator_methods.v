module veloscript_core

struct AsyncGeneratorRequest {
	native_name  string
	args         []Value
	promise_slot int
}

fn async_generator_object(slot int) Value {
	return async_generator_object_with_prototype(slot, async_generator_function_prototype_object())
}

fn async_generator_object_with_prototype(slot int, prototype Value) Value {
	return object_value_with_prototype({}, {
		async_generator_slot_key: number_value(slot)
	}, prototype, 'AsyncGenerator')
}

fn function_value_with_async_generator_prototype(value Value) Value {
	return function_value_with_async_generator_prototype_for_realm(value, default_realm_name)
}

fn function_value_with_async_generator_prototype_for_realm(value Value, realm string) Value {
	mut hidden := value.hidden.clone()
	hidden['prototype'] = async_generator_function_instance_prototype_for_realm(realm)
	return function_value_with_internal_prototype(value_with_own_properties(value, value.fields,
		hidden), async_generator_function_intrinsic_prototype_for_realm(realm))
}

fn function_value_with_internal_prototype(value Value, prototype Value) Value {
	mut hidden := value.hidden.clone()
	if is_object_like_prototype(prototype) {
		hidden[object_prototype_storage_key] = prototype
	}
	return Value{
		...value
		hidden:       hidden
		has_proto:    is_object_like_prototype(prototype)
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
	}
}

fn (mut runtime Runtime) call_async_generator_native_with_receiver(func Value, receiver Value, args []Value) !Value {
	slot_index := if int(func.number) >= 0 {
		int(func.number)
	} else {
		async_generator_receiver_slot(receiver) or {
			return runtime.async_generator_rejected_receiver_promise(func.text)
		}
	}
	return runtime.call_async_generator_native_slot(func.text, slot_index, args)
}

fn (mut runtime Runtime) async_generator_rejected_receiver_promise(native_name string) Value {
	return runtime.settled_promise(error_object_value('TypeError',
		string_value('AsyncGenerator.prototype.${async_generator_native_method_name(native_name)} receiver is not an async generator')),
		true)
}

fn async_generator_receiver_slot(receiver Value) ?int {
	slot := receiver.hidden[async_generator_slot_key] or { return none }
	if slot.kind != .number {
		return none
	}
	return int(slot.number)
}

fn async_generator_function_instanceof(left Value, right Value) bool {
	return left.kind == .func && is_async_generator_function(left) && right.kind == .native_func
		&& right.text in [async_generator_function_constructor_native, other_realm_async_generator_function_constructor_native]
}

fn async_generator_native_method_name(native_name string) string {
	return match native_name {
		async_generator_next_native { 'next' }
		async_generator_return_native { 'return' }
		async_generator_throw_native { 'throw' }
		else { 'method' }
	}
}

fn (mut runtime Runtime) call_async_generator_native_slot(native_name string, slot_index int, args []Value) !Value {
	if slot_index < 0 || slot_index >= runtime.generator_slots.len {
		return runtime.async_generator_rejected_receiver_promise(native_name)
	}
	promise_slot := runtime.add_pending_promise_slot()
	mut slot := runtime.generator_slots[slot_index]
	slot.async_queue << AsyncGeneratorRequest{
		native_name:  native_name
		args:         args.clone()
		promise_slot: promise_slot
	}
	should_drain := !slot.async_executing
	runtime.generator_slots[slot_index] = slot
	if should_drain {
		runtime.drain_async_generator_queue(slot_index)!
	}
	return promise_value(promise_slot)
}

fn (mut runtime Runtime) drain_async_generator_queue(slot_index int) ! {
	for {
		if slot_index < 0 || slot_index >= runtime.generator_slots.len {
			return
		}
		mut slot := runtime.generator_slots[slot_index]
		compact_async_generator_queue(mut slot)
		if slot.async_executing || slot.async_queue_head >= slot.async_queue.len {
			runtime.generator_slots[slot_index] = slot
			return
		}
		request := slot.async_queue[slot.async_queue_head]
		slot.async_queue_head++
		pending_before := async_generator_pending_request_count(slot)
		slot.async_executing = true
		runtime.generator_slots[slot_index] = slot
		mut running_slot := runtime.generator_slots[slot_index]
		result := runtime.run_async_generator_request(mut running_slot, request)!
		live_slot := runtime.generator_slots[slot_index]
		sync_async_generator_pending_queue(mut running_slot, live_slot)
		running_slot.async_executing = true
		queued_after_run := async_generator_pending_request_count(running_slot)
		runtime.generator_slots[slot_index] = running_slot
		runtime.clear_last_call_this_update()
		runtime.settle_async_generator_request(request, result)!
		mut settled_slot := runtime.generator_slots[slot_index]
		settled_slot.async_executing = false
		compact_async_generator_queue(mut settled_slot)
		runtime.generator_slots[slot_index] = settled_slot
		if queued_after_run > pending_before {
			return
		}
	}
}

fn (mut runtime Runtime) run_async_generator_request(mut slot GeneratorSlot, request AsyncGeneratorRequest) !Value {
	runtime.async_generator_depth++
	result := runtime.run_async_generator_request_inner(mut slot, request) or {
		runtime.async_generator_depth--
		return err
	}
	runtime.async_generator_depth--
	return result
}

fn (mut runtime Runtime) run_async_generator_request_inner(mut slot GeneratorSlot, request AsyncGeneratorRequest) !Value {
	if request.native_name == async_generator_return_native {
		if slot.done {
			return runtime.async_generator_completed_return_result(request.args)!
		}
		return runtime.return_generator_slot(mut slot, request.args)!
	}
	if request.native_name == async_generator_throw_native {
		return runtime.throw_generator_slot(mut slot, request.args)!
	}
	return runtime.resume_generator_slot(mut slot, request.args)!
}

fn (mut runtime Runtime) async_generator_completed_return_result(args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	resolved := runtime.promise_resolve_value_with_constructor(value, runtime.lookup('Promise') or {
		builtin_promise_constructor()
	})!
	if runtime.throwing {
		return undefined_value()
	}
	if resolved.kind != .promise {
		return iterator_result(resolved, true)
	}
	slot := runtime.promise_slot(resolved)!
	if !slot.settled {
		return iterator_result(undefined_value(), true)
	}
	if slot.rejected {
		runtime.throwing = true
		runtime.throw_value = slot.value
		return undefined_value()
	}
	return iterator_result(slot.value, true)
}

fn (mut runtime Runtime) settle_async_generator_request(request AsyncGeneratorRequest, result Value) ! {
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(request.promise_slot, thrown, true)!
		return
	}
	unwrapped := runtime.async_generator_unwrap_iterator_result(result)!
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(request.promise_slot, thrown, true)!
		return
	}
	runtime.resolve_promise(request.promise_slot, unwrapped)!
}

fn (mut runtime Runtime) async_generator_unwrap_iterator_result(result Value) !Value {
	if result.kind != .object {
		return result
	}
	value := object_property_lookup(result, 'value')
	if value.kind != .promise {
		return result
	}
	slot := runtime.promise_slot(value)!
	if !slot.settled {
		return result
	}
	if slot.rejected {
		runtime.throwing = true
		runtime.throw_value = slot.value
		return undefined_value()
	}
	return iterator_result(slot.value, object_property_lookup(result, 'done').truthy())
}

fn async_generator_pending_request_count(slot GeneratorSlot) int {
	if slot.async_queue_head >= slot.async_queue.len {
		return 0
	}
	return slot.async_queue.len - slot.async_queue_head
}

fn sync_async_generator_pending_queue(mut running_slot GeneratorSlot, live_slot GeneratorSlot) {
	if live_slot.async_queue_head <= 0 {
		running_slot.async_queue = live_slot.async_queue.clone()
		running_slot.async_queue_head = 0
		return
	}
	if live_slot.async_queue_head >= live_slot.async_queue.len {
		running_slot.async_queue = []AsyncGeneratorRequest{}
		running_slot.async_queue_head = 0
		return
	}
	running_slot.async_queue = live_slot.async_queue[live_slot.async_queue_head..].clone()
	running_slot.async_queue_head = 0
}

fn compact_async_generator_queue(mut slot GeneratorSlot) {
	if slot.async_queue_head <= 0 {
		return
	}
	if slot.async_queue_head >= slot.async_queue.len {
		slot.async_queue = []AsyncGeneratorRequest{}
		slot.async_queue_head = 0
		return
	}
	if slot.async_queue_head >= 16 && slot.async_queue_head * 2 >= slot.async_queue.len {
		slot.async_queue = slot.async_queue[slot.async_queue_head..].clone()
		slot.async_queue_head = 0
	}
}
