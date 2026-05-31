module veloscript_core

const promise_combinator_resolve_native = '__promise_combinator_resolve__'
const promise_combinator_reject_native = '__promise_combinator_reject__'

struct PromiseCombinatorElementSlot {
mut:
	kind            PromiseReactionKind
	aggregate_index int
	item_index      int
	already_called bool
}

fn is_promise_combinator_element_native(name string) bool {
	return name == promise_combinator_resolve_native || name == promise_combinator_reject_native
}

fn (mut runtime Runtime) promise_combinator_element_pair(kind PromiseReactionKind, aggregate_index int, item_index int) (Value, Value) {
	slot := runtime.promise_combinator_elements.len
	runtime.promise_combinator_elements << PromiseCombinatorElementSlot{
		kind:            kind
		aggregate_index: aggregate_index
		item_index:      item_index
	}
	return function_with_metadata(native_function_value(promise_combinator_resolve_native, slot),
		'', 1), function_with_metadata(native_function_value(promise_combinator_reject_native,
		slot), '', 1)
}

fn (mut runtime Runtime) call_promise_combinator_element(func Value, args []Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.promise_combinator_elements.len {
		return error('invalid Promise combinator element slot')
	}
	mut element := runtime.promise_combinator_elements[slot]
	if element.already_called {
		return undefined_value()
	}
	element.already_called = true
	runtime.promise_combinator_elements[slot] = element
	value := if args.len > 0 { args[0] } else { undefined_value() }
	rejected := func.text == promise_combinator_reject_native
	match element.kind {
		.all_item {
			if rejected {
				runtime.promise_all_reject(element.aggregate_index, value)!
			} else {
				runtime.promise_all_resolve_element(element.aggregate_index, element.item_index,
					value)!
			}
		}
		.all_settled_item {
			runtime.promise_all_settled_element(element.aggregate_index, element.item_index,
				value, rejected)!
		}
		.any_item {
			if rejected {
				runtime.promise_any_set_error(element.aggregate_index, element.item_index, value)!
			} else {
				runtime.promise_any_fulfill(element.aggregate_index, value)!
			}
		}
		else {}
	}
	return undefined_value()
}

fn (mut runtime Runtime) promise_all_add_pending(all_index int) {
	mut all := runtime.promise_all_slots[all_index]
	all.pending++
	runtime.promise_all_slots[all_index] = all
}

fn (mut runtime Runtime) promise_all_append_value_slot(all_index int) {
	mut all := runtime.promise_all_slots[all_index]
	all.values << undefined_value()
	runtime.promise_all_slots[all_index] = all
}

fn (mut runtime Runtime) promise_all_resolve_element(all_index int, item_index int, value Value) ! {
	mut all := runtime.promise_all_slots[all_index]
	if all.settled {
		return
	}
	if item_index < 0 || item_index >= all.values.len {
		return error('invalid Promise.all index')
	}
	all.values[item_index] = value
	if all.pending > 0 {
		all.pending--
	}
	done := all.pending == 0
	values := all.values.clone()
	runtime.promise_all_slots[all_index] = all
	if done {
		runtime.promise_all_fulfill(all_index, array_value(values))!
	}
}

fn (mut runtime Runtime) promise_all_settled_element(all_index int, item_index int, value Value, rejected bool) ! {
	runtime.promise_all_resolve_element(all_index, item_index,
		promise_settlement_object(value, rejected))!
}

fn (mut runtime Runtime) promise_any_add_pending(any_index int) {
	mut any := runtime.promise_any_slots[any_index]
	any.pending++
	runtime.promise_any_slots[any_index] = any
}

fn (mut runtime Runtime) promise_any_append_error_slot(any_index int) {
	mut any := runtime.promise_any_slots[any_index]
	any.errors << undefined_value()
	runtime.promise_any_slots[any_index] = any
}
