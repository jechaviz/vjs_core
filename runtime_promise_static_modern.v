module veloscript_core

struct PromiseAnySlot {
mut:
	pending   int
	fulfilled bool
	errors    []Value
	child     int
}

fn (mut runtime Runtime) promise_race(source Value) !Value {
	items := iterable_items(source)!
	child := runtime.add_pending_promise_slot()
	for item in items {
		if item.kind != .promise {
			runtime.settle_promise(child, item, false)!
			return promise_value(child)
		}
		slot := runtime.promise_slot(item)!
		if slot.settled {
			runtime.settle_promise(child, slot.value, slot.rejected)!
			return promise_value(child)
		}
		source_index := runtime.promise_slot_index(item)!
		runtime.queue_promise_reaction(source_index, PromiseReaction{
			kind:  .race_item
			child: child
		})!
	}
	return promise_value(child)
}

fn (mut runtime Runtime) run_race_item_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	runtime.settle_promise(reaction.child, source.value, source.rejected)!
}

fn (mut runtime Runtime) promise_all_settled(source Value) !Value {
	items := iterable_items(source)!
	child := runtime.add_pending_promise_slot()
	mut values := []Value{cap: items.len}
	for _ in 0 .. items.len {
		values << undefined_value()
	}
	all_index := runtime.promise_all_slots.len
	runtime.promise_all_slots << PromiseAllSlot{
		values: values
		child:  child
	}
	for index, item in items {
		if item.kind != .promise {
			runtime.promise_all_set_value(all_index, index, promise_settlement_object(item, false))!
			continue
		}
		slot := runtime.promise_slot(item)!
		if slot.settled {
			runtime.promise_all_set_value(all_index, index, promise_settlement_object(slot.value,
				slot.rejected))!
			continue
		}
		source_index := runtime.promise_slot_index(item)!
		runtime.promise_all_wait_kind(all_index, index, source_index, .all_settled_item)!
	}
	all := runtime.promise_all_slots[all_index]
	if all.pending == 0 {
		runtime.settle_promise(child, array_value(all.values), false)!
	}
	return promise_value(child)
}

fn (mut runtime Runtime) run_all_settled_item_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	mut all := runtime.promise_all_slots[reaction.all_index]
	all.values[reaction.item_index] = promise_settlement_object(source.value, source.rejected)
	all.pending--
	done := all.pending == 0
	values := all.values.clone()
	child := all.child
	runtime.promise_all_slots[reaction.all_index] = all
	if done {
		runtime.settle_promise(child, array_value(values), false)!
	}
}

fn (mut runtime Runtime) promise_any(source Value) !Value {
	items := iterable_items(source)!
	child := runtime.add_pending_promise_slot()
	mut errors := []Value{cap: items.len}
	for _ in 0 .. items.len {
		errors << undefined_value()
	}
	any_index := runtime.promise_any_slots.len
	runtime.promise_any_slots << PromiseAnySlot{
		errors: errors
		child:  child
	}
	if items.len == 0 {
		runtime.promise_any_reject(any_index)!
		return promise_value(child)
	}
	for index, item in items {
		if item.kind != .promise {
			runtime.promise_any_fulfill(any_index, item)!
			return promise_value(child)
		}
		slot := runtime.promise_slot(item)!
		if slot.settled {
			if slot.rejected {
				runtime.promise_any_store_error(any_index, index, slot.value)
			} else {
				runtime.promise_any_fulfill(any_index, slot.value)!
				return promise_value(child)
			}
			continue
		}
		source_index := runtime.promise_slot_index(item)!
		runtime.promise_any_wait(any_index, index, source_index)!
	}
	any := runtime.promise_any_slots[any_index]
	if any.pending == 0 && !any.fulfilled {
		runtime.promise_any_reject(any_index)!
	}
	return promise_value(child)
}

fn (mut runtime Runtime) promise_any_wait(any_index int, item_index int, source int) ! {
	mut any := runtime.promise_any_slots[any_index]
	any.pending++
	runtime.promise_any_slots[any_index] = any
	runtime.queue_promise_reaction(source, PromiseReaction{
		kind:       .any_item
		all_index:  any_index
		item_index: item_index
	})!
}

fn (mut runtime Runtime) run_any_item_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	if source.rejected {
		runtime.promise_any_set_error(reaction.all_index, reaction.item_index, source.value)!
		return
	}
	runtime.promise_any_fulfill(reaction.all_index, source.value)!
}

fn (mut runtime Runtime) promise_any_store_error(any_index int, item_index int, value Value) {
	mut any := runtime.promise_any_slots[any_index]
	any.errors[item_index] = value
	runtime.promise_any_slots[any_index] = any
}

fn (mut runtime Runtime) promise_any_set_error(any_index int, item_index int, value Value) ! {
	mut any := runtime.promise_any_slots[any_index]
	if any.fulfilled {
		return
	}
	any.errors[item_index] = value
	if any.pending > 0 {
		any.pending--
	}
	done := any.pending == 0
	runtime.promise_any_slots[any_index] = any
	if done {
		runtime.promise_any_reject(any_index)!
	}
}

fn (mut runtime Runtime) promise_any_fulfill(any_index int, value Value) ! {
	mut any := runtime.promise_any_slots[any_index]
	if any.fulfilled {
		return
	}
	any.fulfilled = true
	child := any.child
	runtime.promise_any_slots[any_index] = any
	runtime.settle_promise(child, value, false)!
}

fn (mut runtime Runtime) promise_any_reject(any_index int) ! {
	any := runtime.promise_any_slots[any_index]
	runtime.settle_promise(any.child, aggregate_error_value(any.errors), true)!
}

fn (mut runtime Runtime) promise_all_wait_kind(all_index int, item_index int, source int, kind PromiseReactionKind) ! {
	mut all := runtime.promise_all_slots[all_index]
	all.pending++
	child := all.child
	runtime.promise_all_slots[all_index] = all
	runtime.queue_promise_reaction(source, PromiseReaction{
		kind:       kind
		child:      child
		all_index:  all_index
		item_index: item_index
	})!
}

fn promise_settlement_object(value Value, rejected bool) Value {
	if rejected {
		return object_value({
			'status': string_value('rejected')
			'reason': value
		})
	}
	return object_value({
		'status': string_value('fulfilled')
		'value':  value
	})
}

fn aggregate_error_value(errors []Value) Value {
	return object_value_with_text({
		'name':    string_value('AggregateError')
		'message': string_value('All promises were rejected')
		'errors':  array_value(errors)
	}, 'AggregateError')
}
