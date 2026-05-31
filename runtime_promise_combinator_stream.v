module veloscript_core

struct PromiseCombinatorResolved {
	ok    bool
	value Value
}

fn (mut runtime Runtime) promise_all_stream(source Value, constructor Value) !Value {
	setup := runtime.promise_combinator_setup(constructor)!
	if runtime.throwing || !setup.ok {
		return setup.capability.promise
	}
	record := runtime.promise_combinator_iterator(source, setup.capability)!
	if runtime.throwing {
		return setup.capability.promise
	}
	child := runtime.promise_capability_child_slot(setup.capability)!
	all_index := runtime.promise_all_slots.len
	runtime.promise_all_slots << PromiseAllSlot{
		pending: 1
		child:   child
		resolve: setup.capability.resolve
		reject:  setup.capability.reject
	}
	mut current := record
	mut index := 0
	for {
		step := runtime.promise_combinator_step(current, setup.capability)!
		current = promise_combinator_updated_record(current, step)
		if runtime.throwing || step.done {
			break
		}
		runtime.promise_all_append_value_slot(all_index)
		resolved := runtime.promise_combinator_resolve_next(setup, current, step.value)!
		if !resolved.ok {
			return setup.capability.promise
		}
		runtime.promise_all_add_pending(all_index)
		if !runtime.promise_combinator_attach(setup, current, resolved.value, .all_item,
			all_index, index)! {
			return setup.capability.promise
		}
		index++
	}
	if runtime.throwing {
		return setup.capability.promise
	}
	runtime.promise_all_finish_iteration(all_index)!
	return setup.capability.promise
}

fn (mut runtime Runtime) promise_all_settled_stream(source Value, constructor Value) !Value {
	setup := runtime.promise_combinator_setup(constructor)!
	if runtime.throwing || !setup.ok {
		return setup.capability.promise
	}
	record := runtime.promise_combinator_iterator(source, setup.capability)!
	if runtime.throwing {
		return setup.capability.promise
	}
	child := runtime.promise_capability_child_slot(setup.capability)!
	all_index := runtime.promise_all_slots.len
	runtime.promise_all_slots << PromiseAllSlot{
		pending: 1
		child:   child
		resolve: setup.capability.resolve
		reject:  setup.capability.reject
	}
	mut current := record
	mut index := 0
	for {
		step := runtime.promise_combinator_step(current, setup.capability)!
		current = promise_combinator_updated_record(current, step)
		if runtime.throwing || step.done {
			break
		}
		runtime.promise_all_append_value_slot(all_index)
		resolved := runtime.promise_combinator_resolve_next(setup, current, step.value)!
		if !resolved.ok {
			return setup.capability.promise
		}
		runtime.promise_all_add_pending(all_index)
		if !runtime.promise_combinator_attach(setup, current, resolved.value, .all_settled_item,
			all_index, index)! {
			return setup.capability.promise
		}
		index++
	}
	if runtime.throwing {
		return setup.capability.promise
	}
	runtime.promise_all_finish_iteration(all_index)!
	return setup.capability.promise
}

fn (mut runtime Runtime) promise_any_stream(source Value, constructor Value) !Value {
	setup := runtime.promise_combinator_setup(constructor)!
	if runtime.throwing || !setup.ok {
		return setup.capability.promise
	}
	record := runtime.promise_combinator_iterator(source, setup.capability)!
	if runtime.throwing {
		return setup.capability.promise
	}
	child := runtime.promise_capability_child_slot(setup.capability)!
	any_index := runtime.promise_any_slots.len
	runtime.promise_any_slots << PromiseAnySlot{
		pending: 1
		child:   child
		resolve: setup.capability.resolve
		reject:  setup.capability.reject
	}
	mut current := record
	mut index := 0
	for {
		step := runtime.promise_combinator_step(current, setup.capability)!
		current = promise_combinator_updated_record(current, step)
		if runtime.throwing || step.done {
			break
		}
		runtime.promise_any_append_error_slot(any_index)
		resolved := runtime.promise_combinator_resolve_next(setup, current, step.value)!
		if !resolved.ok {
			return setup.capability.promise
		}
		runtime.promise_any_add_pending(any_index)
		if !runtime.promise_combinator_attach(setup, current, resolved.value, .any_item,
			any_index, index)! {
			return setup.capability.promise
		}
		index++
	}
	if runtime.throwing {
		return setup.capability.promise
	}
	runtime.promise_any_finish_iteration(any_index)!
	return setup.capability.promise
}

fn (mut runtime Runtime) promise_race_stream(source Value, constructor Value) !Value {
	setup := runtime.promise_combinator_setup(constructor)!
	if runtime.throwing || !setup.ok {
		return setup.capability.promise
	}
	record := runtime.promise_combinator_iterator(source, setup.capability)!
	if runtime.throwing {
		return setup.capability.promise
	}
	mut current := record
	for {
		step := runtime.promise_combinator_step(current, setup.capability)!
		current = promise_combinator_updated_record(current, step)
		if runtime.throwing || step.done {
			break
		}
		resolved := runtime.promise_combinator_resolve_next(setup, current, step.value)!
		if !resolved.ok {
			return setup.capability.promise
		}
		if !runtime.promise_combinator_attach(setup, current, resolved.value, .race_item,
			0, 0)! {
			return setup.capability.promise
		}
	}
	return setup.capability.promise
}

fn (mut runtime Runtime) promise_combinator_iterator(source Value, capability PromiseCapability) !IteratorDirectRecord {
	record := runtime.iterator_from_flattenable_record(source) or {
		runtime.reject_promise_capability(capability.reject,
			runtime.promise_capability_child_slot(capability)!,
			error_object_value('TypeError', string_value(err.msg())))!
		return IteratorDirectRecord{}
	}
	if runtime.throwing {
		runtime.reject_promise_capability_from_throw(capability)!
		return IteratorDirectRecord{}
	}
	return record
}

fn (mut runtime Runtime) promise_combinator_step(record IteratorDirectRecord, capability PromiseCapability) !IteratorZipStep {
	step := runtime.iterator_step_value(record)!
	if runtime.throwing {
		runtime.reject_promise_capability_from_throw(capability)!
	}
	return step
}

fn promise_combinator_updated_record(record IteratorDirectRecord, step IteratorZipStep) IteratorDirectRecord {
	return IteratorDirectRecord{
		iterator: record.iterator
		next:     step.next
	}
}

fn (mut runtime Runtime) promise_combinator_resolve_next(setup PromiseCombinatorSetup, record IteratorDirectRecord, item Value) !PromiseCombinatorResolved {
	resolved := runtime.call_callable_value_preserving_this_update(setup.resolve, [item],
		setup.constructor) or {
		runtime.promise_combinator_close_reject_value(record, setup.capability,
			error_object_value('TypeError', string_value(err.msg())))!
		return PromiseCombinatorResolved{}
	}
	if runtime.throwing {
		runtime.promise_combinator_close_reject_current(record, setup.capability)!
		return PromiseCombinatorResolved{}
	}
	return PromiseCombinatorResolved{
		ok:    true
		value: resolved
	}
}

fn (mut runtime Runtime) promise_combinator_attach(setup PromiseCombinatorSetup, record IteratorDirectRecord, resolved Value, kind PromiseReactionKind, aggregate_index int, item_index int) !bool {
	then := runtime.object_get_property_value(resolved, 'then')!
	if runtime.throwing {
		runtime.promise_combinator_close_reject_current(record, setup.capability)!
		return false
	}
	if !is_callable(then) {
		runtime.promise_combinator_close_reject_value(record, setup.capability,
			error_object_value('TypeError', string_value('Promise combinator item then is not callable')))!
		return false
	}
	if resolved.kind == .promise && promise_combinator_uses_intrinsic_then(then) {
		return runtime.promise_combinator_attach_intrinsic(setup, resolved, kind,
			aggregate_index, item_index)!
	}
	return runtime.promise_combinator_call_then(setup, record, resolved, then, kind,
		aggregate_index, item_index)!
}

fn promise_combinator_uses_intrinsic_then(then Value) bool {
	return then.kind == .native_func && then.text == 'Promise.prototype.then'
}

fn (mut runtime Runtime) promise_combinator_attach_intrinsic(setup PromiseCombinatorSetup, resolved Value, kind PromiseReactionKind, aggregate_index int, item_index int) !bool {
	slot := runtime.promise_slot(resolved)!
	if slot.settled {
		return runtime.promise_combinator_settle_now(setup, kind, aggregate_index, item_index,
			slot.value, slot.rejected)!
	}
	source_index := runtime.promise_slot_index(resolved)!
	reaction := match kind {
		.race_item {
			PromiseReaction{
				kind:    .race_item
				child:   runtime.promise_capability_child_slot(setup.capability)!
				resolve: setup.capability.resolve
				reject:  setup.capability.reject
			}
		}
		else {
			PromiseReaction{
				kind:       kind
				all_index:  aggregate_index
				item_index: item_index
			}
		}
	}
	runtime.react_or_queue(source_index, reaction)!
	return true
}

fn (mut runtime Runtime) promise_combinator_settle_now(setup PromiseCombinatorSetup, kind PromiseReactionKind, aggregate_index int, item_index int, value Value, rejected bool) !bool {
	match kind {
		.all_item {
			if rejected {
				runtime.promise_all_reject(aggregate_index, value)!
				return false
			}
			runtime.promise_all_resolve_element(aggregate_index, item_index, value)!
		}
		.all_settled_item {
			runtime.promise_all_settled_element(aggregate_index, item_index, value, rejected)!
		}
		.any_item {
			if rejected {
				runtime.promise_any_set_error(aggregate_index, item_index, value)!
			} else {
				runtime.promise_any_fulfill(aggregate_index, value)!
				return false
			}
		}
		.race_item {
			runtime.settle_promise_capability(setup.capability,
				runtime.promise_capability_child_slot(setup.capability)!, value, rejected)!
			return false
		}
		else {}
	}
	return true
}

fn (mut runtime Runtime) promise_combinator_call_then(setup PromiseCombinatorSetup, record IteratorDirectRecord, resolved Value, then Value, kind PromiseReactionKind, aggregate_index int, item_index int) !bool {
	args := if kind == .race_item {
		[setup.capability.resolve, setup.capability.reject]
	} else {
		resolve_element, reject_element := runtime.promise_combinator_element_pair(kind,
			aggregate_index, item_index)
		[resolve_element, reject_element]
	}
	runtime.call_callable_value_preserving_this_update(then, args, resolved) or {
		runtime.promise_combinator_close_reject_value(record, setup.capability,
			error_object_value('TypeError', string_value(err.msg())))!
		return false
	}
	if runtime.throwing {
		runtime.promise_combinator_close_reject_current(record, setup.capability)!
		return false
	}
	return true
}

fn (mut runtime Runtime) promise_combinator_close_reject_current(record IteratorDirectRecord, capability PromiseCapability) ! {
	runtime.iterator_close_record_preserving_throw(record)
	runtime.reject_promise_capability_from_throw(capability)!
}

fn (mut runtime Runtime) promise_combinator_close_reject_value(record IteratorDirectRecord, capability PromiseCapability, value Value) ! {
	runtime.throwing = true
	runtime.throw_value = value
	runtime.promise_combinator_close_reject_current(record, capability)!
}
