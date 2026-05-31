module veloscript_core

struct PromiseAnySlot {
mut:
	pending   int
	settled   bool
	fulfilled bool
	errors    []Value
	child     int
	resolve   Value
	reject    Value
}

fn (mut runtime Runtime) promise_race(source Value, constructor Value) !Value {
	return runtime.promise_race_stream(source, constructor)!
}

fn (mut runtime Runtime) run_race_item_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	if source.rejected {
		runtime.reject_promise_reaction(reaction, source.value)!
		return
	}
	runtime.resolve_promise_reaction(reaction, source.value)!
}

fn (mut runtime Runtime) promise_all_settled(source Value, constructor Value) !Value {
	return runtime.promise_all_settled_stream(source, constructor)!
}

fn (mut runtime Runtime) run_all_settled_item_reaction(reaction PromiseReaction, source PromiseSlot) ! {
	runtime.promise_all_settled_element(reaction.all_index, reaction.item_index, source.value,
		source.rejected)!
}

fn (mut runtime Runtime) promise_any(source Value, constructor Value) !Value {
	return runtime.promise_any_stream(source, constructor)!
}

fn (mut runtime Runtime) promise_any_wait(any_index int, item_index int, source int) ! {
	mut any := runtime.promise_any_slots[any_index]
	any.pending++
	runtime.promise_any_slots[any_index] = any
	runtime.react_or_queue(source, PromiseReaction{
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
	if any.settled {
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
	if any.settled {
		return
	}
	any.settled = true
	any.fulfilled = true
	child := any.child
	resolve := any.resolve
	reject := any.reject
	runtime.promise_any_slots[any_index] = any
	runtime.resolve_promise_capability(resolve, child, value)!
	if runtime.throwing {
		runtime.reject_promise_capability_from_current(reject, child)!
	}
}

fn (mut runtime Runtime) promise_any_reject(any_index int) ! {
	mut any := runtime.promise_any_slots[any_index]
	if any.settled {
		return
	}
	any.settled = true
	runtime.promise_any_slots[any_index] = any
	runtime.reject_promise_capability(any.reject, any.child, aggregate_error_value(any.errors))!
}

fn (mut runtime Runtime) promise_any_finish_iteration(any_index int) ! {
	mut any := runtime.promise_any_slots[any_index]
	if any.pending > 0 {
		any.pending--
	}
	done := any.pending == 0 && !any.settled
	runtime.promise_any_slots[any_index] = any
	if done {
		runtime.promise_any_reject(any_index)!
	}
}

fn (mut runtime Runtime) promise_all_wait_kind(all_index int, item_index int, source int, kind PromiseReactionKind) ! {
	mut all := runtime.promise_all_slots[all_index]
	all.pending++
	child := all.child
	runtime.promise_all_slots[all_index] = all
	runtime.react_or_queue(source, PromiseReaction{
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
	return aggregate_error_object_value(errors, string_value('All promises were rejected'),
		undefined_value())
}
