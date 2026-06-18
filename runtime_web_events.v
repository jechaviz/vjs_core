module vjs_core

// Minimal Event / CustomEvent constructors. Real-site scripts routinely do
// `new Event('x')` / `new CustomEvent('x', { detail })`; without these the
// engine threw "new target is not a constructor" and aborted the whole script.
// The stub exposes the common read properties (type, detail, bubbles,
// cancelable, defaultPrevented) and no-op methods so scripts proceed.
const event_constructor_names = ['Event', 'CustomEvent']

fn is_event_constructor(name string) bool {
	return name in event_constructor_names
}

fn (mut runtime Runtime) new_event_value(name string, args []Value) Value {
	event_type := if args.len > 0 { runtime.to_js_string_value(args[0]) or { '' } } else { '' }
	mut detail := undefined_value()
	if name == 'CustomEvent' && args.len > 1 && args[1].kind == .object {
		detail = object_property_lookup(args[1], 'detail')
	}
	mut fields := map[string]Value{}
	fields['type'] = string_value(event_type)
	fields['detail'] = detail
	fields['bubbles'] = bool_value(false)
	fields['cancelable'] = bool_value(false)
	fields['defaultPrevented'] = bool_value(false)
	fields['preventDefault'] = native_function_value('Event.noop', 0)
	fields['stopPropagation'] = native_function_value('Event.noop', 0)
	fields['stopImmediatePropagation'] = native_function_value('Event.noop', 0)
	return object_value_with_text(fields, 'Event')
}

fn is_event_native(name string) bool {
	return name == 'Event.noop'
}

// AbortController stub: common in fetch code (`new AbortController()`, pass
// .signal to fetch). The engine has no live abort propagation, so abort() and
// the signal's listeners are no-ops and signal.aborted stays false.
fn is_abort_constructor(name string) bool {
	return name == 'AbortController'
}

fn abort_signal_value() Value {
	mut s := map[string]Value{}
	s['aborted'] = bool_value(false)
	s['reason'] = undefined_value()
	s['onabort'] = undefined_value()
	s['addEventListener'] = native_function_value('Event.noop', 0)
	s['removeEventListener'] = native_function_value('Event.noop', 0)
	s['dispatchEvent'] = native_function_value('Event.noop', 0)
	return object_value_with_text(s, 'AbortSignal')
}

fn abort_controller_value() Value {
	mut c := map[string]Value{}
	c['signal'] = abort_signal_value()
	c['abort'] = native_function_value('Event.noop', 0)
	return object_value_with_text(c, 'AbortController')
}
