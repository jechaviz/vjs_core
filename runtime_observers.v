module vjs_core

// MutationObserver is implemented for real against the DomOp stream: observe()
// records which element (and which mutation categories) to watch plus a
// watermark into runtime.ops, and takeRecords() synthesizes MutationRecords
// from the ops emitted since that watermark that target the observed element,
// then advances the watermark (drain semantics). The engine runs a script to
// completion synchronously with no async task queue, so records are delivered
// on takeRecords() rather than via a queued callback — that is the observable,
// non-faked subset real bundles rely on (feature-detect + takeRecords()).
//
// IntersectionObserver/ResizeObserver/PerformanceObserver stay honest no-ops:
// the engine has no layout, intersection, or performance-timeline feedback to
// derive their records from, so they expose the same method surface with empty
// takeRecords() rather than fabricating measurements.
const observer_constructor_names = ['MutationObserver', 'IntersectionObserver',
	'ResizeObserver', 'PerformanceObserver']

// observer_id_key stores the runtime observer-slot index on the observer object
// so observe()/takeRecords()/disconnect() reach the right state via `this`.
const observer_id_key = '__velo_observer_id'

// ObserverSlot holds the live state of a MutationObserver between observe() and
// takeRecords(). Non-mutation observers get a slot too (is_mutation=false) so
// the method surface is uniform, but their takeRecords() always drains empty.
struct ObserverSlot {
mut:
	is_mutation     bool
	observing       bool
	target_selector string
	watch_attrs     bool
	watch_child     bool
	watch_subtree   bool
	// ops_watermark is the runtime.ops length captured at observe() time; ops at
	// or after it are candidate mutations for the next takeRecords().
	ops_watermark int
}

fn is_observer_constructor(name string) bool {
	return name in observer_constructor_names
}

// observer_value allocates an observer slot and returns the observer object with
// its slot id stashed in a hidden field. `name` selects mutation vs no-op
// semantics.
fn (mut runtime Runtime) observer_value(name string) Value {
	id := runtime.observer_slots.len
	runtime.observer_slots << ObserverSlot{
		is_mutation: name == 'MutationObserver'
	}
	mut fields := map[string]Value{}
	fields['observe'] = native_function_value('Observer.observe', 0)
	fields['disconnect'] = native_function_value('Observer.disconnect', 0)
	fields['unobserve'] = native_function_value('Observer.unobserve', 0)
	fields['takeRecords'] = native_function_value('Observer.takeRecords', 0)
	hidden := {
		observer_id_key: number_value(id)
	}
	return object_value_with_hidden(fields, hidden, 'Observer')
}

fn is_observer_native(name string) bool {
	return name.starts_with('Observer.')
}

// observer_slot_id reads the slot index a receiver observer object points at, or
// -1 when the value is not an observer object.
fn observer_slot_id(this_arg Value) int {
	id_value := object_property_lookup(this_arg, observer_id_key)
	if id_value.kind != .number {
		return -1
	}
	return int(id_value.number)
}

// call_observer_native dispatches observe/disconnect/unobserve/takeRecords on an
// observer receiver. `args` are the evaluated call arguments (observe(target,
// options)); `this_arg` is the observer object carrying the slot id.
fn (mut runtime Runtime) call_observer_native(name string, this_arg Value, args []Value) Value {
	id := observer_slot_id(this_arg)
	if id < 0 || id >= runtime.observer_slots.len {
		// Receiver lost its slot (e.g. method detached); preserve prior behavior.
		if name == 'Observer.takeRecords' {
			return array_value([]Value{})
		}
		return undefined_value()
	}
	match name {
		'Observer.observe' {
			runtime.observer_observe(id, args)
			return undefined_value()
		}
		'Observer.takeRecords' {
			return runtime.observer_take_records(id)
		}
		'Observer.disconnect' {
			runtime.observer_slots[id].observing = false
			// Pending records are discarded on disconnect (spec: empty record queue).
			runtime.observer_slots[id].ops_watermark = runtime.ops.len
			return undefined_value()
		}
		'Observer.unobserve' {
			runtime.observer_slots[id].observing = false
			return undefined_value()
		}
		else {
			return undefined_value()
		}
	}
}

// observer_observe records the target selector, option flags, and the current
// ops watermark so subsequent mutations become records.
fn (mut runtime Runtime) observer_observe(id int, args []Value) {
	mut slot := runtime.observer_slots[id]
	slot.observing = true
	slot.target_selector = if args.len > 0 { observer_target_selector(args[0]) } else { '' }
	if args.len > 1 && args[1].kind == .object {
		options := args[1]
		slot.watch_attrs = observer_option_flag(options, 'attributes')
		slot.watch_child = observer_option_flag(options, 'childList')
		slot.watch_subtree = observer_option_flag(options, 'subtree')
	}
	// A childList observer with no explicit attributes option still ignores
	// attribute mutations; default flags above already encode that.
	slot.ops_watermark = runtime.ops.len
	runtime.observer_slots[id] = slot
}

// observer_target_selector resolves the observe() target argument to a selector.
// A DOM element value carries its own selector; `document` and anything else
// resolve to an empty selector, meaning "match any observed op".
fn observer_target_selector(target Value) string {
	if target.kind == .dom_node {
		return target.selector
	}
	return ''
}

fn observer_option_flag(options Value, key string) bool {
	value := object_property_lookup(options, key)
	return value.truthy()
}

// observer_take_records builds MutationRecords from ops emitted since the slot's
// watermark that match the observed target and enabled categories, then advances
// the watermark so the queue drains (a second takeRecords() returns []).
fn (mut runtime Runtime) observer_take_records(id int) Value {
	slot := runtime.observer_slots[id]
	mut records := []Value{}
	if slot.observing {
		for i in slot.ops_watermark .. runtime.ops.len {
			op := runtime.ops[i]
			if record := observer_record_for_op(slot, op) {
				records << record
			}
		}
	}
	runtime.observer_slots[id].ops_watermark = runtime.ops.len
	return array_value(records)
}

// observer_record_for_op maps one DomOp to a MutationRecord if the slot observes
// the op's target and category, else none.
fn observer_record_for_op(slot ObserverSlot, op DomOp) ?Value {
	if !observer_matches_target(slot, op.selector) {
		return none
	}
	match op.kind {
		.set_attr, .remove_attr {
			if !slot.watch_attrs {
				return none
			}
			return mutation_record('attributes', op.selector, op.name)
		}
		.add_class, .remove_class {
			if !slot.watch_attrs {
				return none
			}
			// classList mutations are attribute mutations on `class`.
			return mutation_record('attributes', op.selector, 'class')
		}
		.set_style {
			if !slot.watch_attrs {
				return none
			}
			// Inline-style writes are attribute mutations on `style`.
			return mutation_record('attributes', op.selector, 'style')
		}
		.append_child, .insert_before, .replace_child, .remove_node {
			if !slot.watch_child {
				return none
			}
			return mutation_record('childList', op.selector, '')
		}
		else {
			return none
		}
	}
}

// observer_matches_target reports whether an op on `op_selector` is in scope for
// the slot. An empty observed selector (e.g. observe(document, ...)) matches any
// op; otherwise the selectors must match exactly.
fn observer_matches_target(slot ObserverSlot, op_selector string) bool {
	if slot.target_selector == '' {
		return true
	}
	return slot.target_selector == op_selector
}

// mutation_record builds a plain MutationRecord object with the observable
// subset (type, target, attributeName, addedNodes, removedNodes). Node lists are
// empty arrays — the engine tracks ops, not detached node handles — but they are
// present so `record.addedNodes.length` reads work.
fn mutation_record(mutation_type string, target_selector string, attribute_name string) Value {
	mut fields := map[string]Value{}
	fields['type'] = string_value(mutation_type)
	fields['target'] = if target_selector != '' {
		dom_node_value(target_selector)
	} else {
		null_value()
	}
	fields['attributeName'] = if attribute_name != '' {
		string_value(attribute_name)
	} else {
		null_value()
	}
	fields['addedNodes'] = array_value([]Value{})
	fields['removedNodes'] = array_value([]Value{})
	fields['oldValue'] = null_value()
	return object_value_with_text(fields, '')
}
