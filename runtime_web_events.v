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

// matchMedia stub: window.matchMedia(q) -> a MediaQueryList that never matches
// (no live viewport), with no-op listener methods. Common in responsive scripts.
fn media_query_list_value(query string) Value {
	mut f := map[string]Value{}
	f['matches'] = bool_value(false)
	f['media'] = string_value(query)
	f['onchange'] = null_value()
	f['addListener'] = native_function_value('Event.noop', 0)
	f['removeListener'] = native_function_value('Event.noop', 0)
	f['addEventListener'] = native_function_value('Event.noop', 0)
	f['removeEventListener'] = native_function_value('Event.noop', 0)
	f['dispatchEvent'] = native_function_value('Event.noop', 0)
	return object_value_with_text(f, 'MediaQueryList')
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

// TextEncoder/TextDecoder: real UTF-8 codec. encode(str) -> array of byte
// numbers; decode(bytes) -> string. Common in scripts that hash/serialize text.
fn is_text_codec_constructor(name string) bool {
	return name == 'TextEncoder' || name == 'TextDecoder'
}

fn text_codec_value(name string) Value {
	mut f := map[string]Value{}
	f['encoding'] = string_value('utf-8')
	if name == 'TextEncoder' {
		f['encode'] = native_function_value('TextEncoder.encode', 1)
		return object_value_with_text(f, 'TextEncoder')
	}
	f['decode'] = native_function_value('TextDecoder.decode', 1)
	return object_value_with_text(f, 'TextDecoder')
}

fn is_text_codec_native(name string) bool {
	return name == 'TextEncoder.encode' || name == 'TextDecoder.decode'
}

fn (mut runtime Runtime) call_text_codec_native(name string, args []Value) !Value {
	if name == 'TextEncoder.encode' {
		s := if args.len > 0 { runtime.to_js_string_value(args[0]) or { '' } } else { '' }
		mut items := []Value{cap: s.len}
		for b in s.bytes() {
			items << number_value(f64(b))
		}
		return array_value(items)
	}
	// TextDecoder.decode(bytes)
	if args.len > 0 && args[0].kind == .array {
		mut bytes := []u8{cap: args[0].items.len}
		for it in args[0].items {
			bytes << u8(int(to_number(it)) & 0xff)
		}
		return string_value(bytes.bytestr())
	}
	return string_value('')
}
