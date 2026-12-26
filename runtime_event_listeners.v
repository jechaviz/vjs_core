module vjs_core

// EventListenerSlot is one registered (target, type, callback) entry created by
// addEventListener on document / window / an element. The registry is the live
// backing store for add/removeEventListener and for the synthetic
// DOMContentLoaded and load dispatch performed at the end of a run; it is NOT a
// status stub — the stored callback Value is actually invoked on dispatch.
struct EventListenerSlot {
	target_key string // 'document', 'window', or 'node:<selector>'
	event_name string
	once       bool
mut:
	callback Value
	removed  bool
}

// live_event_listener_count reports how many listeners remain registered (not
// removed) — surfaced as a diagnostic so the host can observe that
// addEventListener wiring actually took effect.
fn (runtime Runtime) live_event_listener_count() int {
	mut count := 0
	for slot in runtime.event_listeners {
		if !slot.removed {
			count++
		}
	}
	return count
}

// event_target_key maps an event-target Value to the stable key used to group
// its listeners. Returns none for values that are not event targets (so the
// caller falls through to ordinary member handling).
fn (runtime Runtime) event_target_key(base Value) ?string {
	if base.kind == .dom_node {
		return 'node:${base.selector}'
	}
	if base.kind == .object {
		if document_object_is_lazy(base) {
			return 'document'
		}
		if is_runtime_global_object(base) {
			return 'window'
		}
	}
	return none
}

// is_event_target_method reports whether `name` is one of the EventTarget
// interface methods the registry handles.
fn is_event_target_method(name string) bool {
	return name == 'addEventListener' || name == 'removeEventListener'
		|| name == 'dispatchEvent'
}

// call_event_target_method handles addEventListener / removeEventListener /
// dispatchEvent for document, window and element targets, backed by the live
// listener registry. Returns handled=false when `base` is not an event target
// so the caller can keep its existing dispatch.
fn (mut runtime Runtime) call_event_target_method(method string, base Value, args []Expr) !DocumentCallResult {
	target_key := runtime.event_target_key(base) or { return DocumentCallResult{} }
	if !is_event_target_method(method) {
		return DocumentCallResult{}
	}
	match method {
		'addEventListener' {
			if !runtime.policy.allow_events {
				return error('events blocked by policy')
			}
			event_name := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { '' }
			callback := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
			once := runtime.add_event_listener_once_option(args)!
			if is_callable(callback) {
				runtime.event_listeners << EventListenerSlot{
					target_key: target_key
					event_name: event_name
					once:       once
					callback:   callback
				}
				// Keep emitting the host-visible op so a live document binding can
				// still attach a native handler; the registry runs the JS callback.
				runtime.ops << dom_op(.add_event, dom_event_op_selector(base), event_name,
					'callback', 0)
			}
			return handled_document_call(undefined_value())
		}
		'removeEventListener' {
			event_name := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { '' }
			callback := if args.len > 1 { runtime.eval_expr(args[1])! } else { undefined_value() }
			runtime.remove_event_listener(target_key, event_name, callback)
			return handled_document_call(undefined_value())
		}
		'dispatchEvent' {
			event := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
			event_name := dispatch_event_type(event)
			runtime.fire_event_listeners(target_key, event_name, event)!
			// Per spec dispatchEvent returns false when the event was cancelled
			// (preventDefault on a cancelable event); otherwise true.
			return handled_document_call(bool_value(!dispatch_event_default_prevented(event)))
		}
		else {
			return DocumentCallResult{}
		}
	}
}

// add_event_listener_once_option reads the `{ once: true }` option (object form)
// from addEventListener's third argument, the only listener option that changes
// registry bookkeeping.
fn (mut runtime Runtime) add_event_listener_once_option(args []Expr) !bool {
	if args.len < 3 {
		return false
	}
	options := runtime.eval_expr(args[2])!
	if options.kind != .object {
		return false
	}
	return object_property_lookup(options, 'once').truthy()
}

// dom_event_op_selector returns the selector recorded in the add_event DomOp for
// the given target. Document and window have no element selector.
fn dom_event_op_selector(base Value) string {
	if base.kind == .dom_node {
		return base.selector
	}
	return ''
}

// remove_event_listener marks every matching (type, callback) slot removed so it
// no longer fires. Marking (rather than deleting) keeps indices stable if a
// dispatch is iterating the registry.
fn (mut runtime Runtime) remove_event_listener(target_key string, event_name string, callback Value) {
	for mut slot in runtime.event_listeners {
		if slot.removed {
			continue
		}
		if slot.target_key == target_key && slot.event_name == event_name
			&& same_value(slot.callback, callback) {
			slot.removed = true
		}
	}
}

// fire_event_listeners invokes, in registration order, every live listener for
// (target_key, event_name), passing the event object as the sole argument and
// the target value as `this`. `once` listeners are removed after firing. A
// listener that throws aborts the dispatch (the runtime.throwing flag stops the
// loop) so the abrupt completion propagates like any other uncaught error.
fn (mut runtime Runtime) fire_event_listeners(target_key string, event_name string, event Value) ! {
	this_value := runtime.event_target_this_value(target_key)
	// Snapshot the indices first: a handler may add listeners (which must not run
	// for this same dispatch) and removing `once` slots must not skip entries.
	mut indices := []int{}
	for index, slot in runtime.event_listeners {
		if !slot.removed && slot.target_key == target_key && slot.event_name == event_name {
			indices << index
		}
	}
	for index in indices {
		if index >= runtime.event_listeners.len {
			continue
		}
		slot := runtime.event_listeners[index]
		if slot.removed {
			continue
		}
		if slot.once {
			runtime.event_listeners[index].removed = true
		}
		runtime.call_callable_value(slot.callback, [event], this_value)!
		if runtime.throwing {
			return
		}
	}
}

// event_target_this_value resolves the `this` value handlers receive: the live
// document/window object or the element value addressed by the node selector.
fn (runtime Runtime) event_target_this_value(target_key string) Value {
	if target_key == 'document' {
		return runtime.global_scope_binding_value('document') or { undefined_value() }
	}
	if target_key == 'window' {
		return runtime.global_this_value()
	}
	if target_key.starts_with('node:') {
		return dom_node_value(target_key['node:'.len..])
	}
	return undefined_value()
}

// dispatch_lifecycle_event fires a synthetic page-lifecycle event
// (DOMContentLoaded on document+window, load on window) through the registry so
// handlers registered with addEventListener run. It is idempotent for `load`.
fn (mut runtime Runtime) dispatch_lifecycle_event(event_name string) ! {
	if event_name == 'load' {
		if runtime.dispatched_load_events {
			return
		}
		runtime.dispatched_load_events = true
	}
	event := runtime.synthetic_lifecycle_event(event_name)
	if event_name == 'DOMContentLoaded' {
		runtime.fire_event_listeners('document', event_name, event)!
		if runtime.throwing {
			return
		}
	}
	runtime.fire_event_listeners('window', event_name, event)!
}

// synthetic_lifecycle_event builds the Event object passed to lifecycle
// handlers, reusing the shared Event shape so `event.type` / preventDefault work.
fn (mut runtime Runtime) synthetic_lifecycle_event(event_name string) Value {
	return runtime.new_event_value('Event', [string_value(event_name)])
}

// dispatch_event_type extracts the `type` of an Event passed to dispatchEvent.
fn dispatch_event_type(event Value) string {
	if event.kind == .object {
		t := object_property_lookup(event, 'type')
		if t.kind == .str {
			return t.text
		}
	}
	return ''
}

// dispatch_event_default_prevented reports whether `defaultPrevented` is set on
// the dispatched Event (controls dispatchEvent's boolean return).
fn dispatch_event_default_prevented(event Value) bool {
	if event.kind == .object {
		return object_property_lookup(event, 'defaultPrevented').truthy()
	}
	return false
}
