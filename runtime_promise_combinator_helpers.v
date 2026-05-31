module veloscript_core

struct PromiseCombinatorSetup {
	ok          bool
	constructor Value
	capability  PromiseCapability
	resolve     Value
}

struct PromiseCombinatorItems {
	ok    bool
	items []Value
}

fn (mut runtime Runtime) promise_combinator_setup(constructor Value) !PromiseCombinatorSetup {
	promise_constructor := runtime.promise_static_receiver_constructor(constructor)!
	if runtime.throwing {
		return PromiseCombinatorSetup{}
	}
	capability := runtime.new_promise_capability(promise_constructor)!
	if runtime.throwing {
		return PromiseCombinatorSetup{}
	}
	resolve := runtime.object_get_property_value(promise_constructor, 'resolve')!
	if runtime.throwing {
		runtime.reject_promise_capability_from_throw(capability)!
		return PromiseCombinatorSetup{
			capability: capability
		}
	}
	if !is_callable(resolve) {
		runtime.reject_promise_capability(capability.reject,
			runtime.promise_capability_child_slot(capability)!,
			error_object_value('TypeError', string_value('Promise resolve is not callable')))!
		return PromiseCombinatorSetup{
			capability: capability
		}
	}
	return PromiseCombinatorSetup{
		ok:          true
		constructor: promise_constructor
		capability:  capability
		resolve:     resolve
	}
}

fn (mut runtime Runtime) promise_combinator_items(source Value, capability PromiseCapability) !PromiseCombinatorItems {
	items := runtime.iterable_items_value(source) or {
		runtime.reject_promise_capability(capability.reject,
			runtime.promise_capability_child_slot(capability)!,
			error_object_value('TypeError', string_value(err.msg())))!
		return PromiseCombinatorItems{}
	}
	if runtime.throwing {
		runtime.reject_promise_capability_from_throw(capability)!
		return PromiseCombinatorItems{}
	}
	return PromiseCombinatorItems{
		ok:    true
		items: items
	}
}

fn (mut runtime Runtime) promise_combinator_resolved_item(setup PromiseCombinatorSetup, item Value) !Value {
	resolved := runtime.call_callable_value_preserving_this_update(setup.resolve, [item],
		setup.constructor) or {
		runtime.reject_promise_capability(setup.capability.reject,
			runtime.promise_capability_child_slot(setup.capability)!,
			error_object_value('TypeError', string_value(err.msg())))!
		return undefined_value()
	}
	if runtime.throwing {
		runtime.reject_promise_capability_from_throw(setup.capability)!
		return undefined_value()
	}
	promise_item := runtime.promise_resolve_value(resolved)!
	if runtime.throwing {
		runtime.reject_promise_capability_from_throw(setup.capability)!
		return undefined_value()
	}
	return promise_item
}

fn (mut runtime Runtime) promise_combinator_item_ok(capability PromiseCapability) bool {
	if runtime.throwing {
		runtime.reject_promise_capability_from_throw(capability) or {}
		return false
	}
	return true
}

fn (mut runtime Runtime) promise_all_finish_iteration(all_index int) ! {
	mut all := runtime.promise_all_slots[all_index]
	if all.pending > 0 {
		all.pending--
	}
	done := all.pending == 0 && !all.settled
	values := all.values.clone()
	runtime.promise_all_slots[all_index] = all
	if done {
		runtime.promise_all_fulfill(all_index, array_value(values))!
	}
}

fn (mut runtime Runtime) promise_capability_child_slot(capability PromiseCapability) !int {
	if capability.promise.kind == .promise {
		return runtime.promise_slot_index(capability.promise)!
	}
	return -1
}

fn (mut runtime Runtime) settle_promise_capability(capability PromiseCapability, child int, value Value, rejected bool) ! {
	if rejected {
		runtime.reject_promise_capability(capability.reject, child, value)!
		return
	}
	runtime.resolve_promise_capability(capability.resolve, child, value)!
}

fn (mut runtime Runtime) resolve_promise_capability(resolve Value, child int, value Value) ! {
	if is_callable(resolve) {
		runtime.call_callable_value_preserving_this_update(resolve, [value], undefined_value())!
		return
	}
	if child >= 0 {
		runtime.settle_promise(child, value, false)!
	}
}

fn (mut runtime Runtime) reject_promise_capability(reject Value, child int, value Value) ! {
	if is_callable(reject) {
		runtime.call_callable_value_preserving_this_update(reject, [value], undefined_value())!
		return
	}
	if child >= 0 {
		runtime.settle_promise(child, value, true)!
	}
}

fn (mut runtime Runtime) reject_promise_capability_from_throw(capability PromiseCapability) ! {
	thrown := runtime.throw_value
	runtime.throwing = false
	runtime.throw_value = undefined_value()
	runtime.reject_promise_capability(capability.reject,
		runtime.promise_capability_child_slot(capability)!, thrown)!
}

fn (mut runtime Runtime) reject_promise_capability_from_current(reject Value, child int) ! {
	thrown := runtime.throw_value
	runtime.throwing = false
	runtime.throw_value = undefined_value()
	runtime.reject_promise_capability(reject, child, thrown)!
}
