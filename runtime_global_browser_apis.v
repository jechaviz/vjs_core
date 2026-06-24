module vjs_core

import encoding.base64

// Common browser globals (console, navigator, location, history, storage,
// crypto, performance) so real-world scripts that touch them run instead of
// aborting on an unknown reference. Objects expose native methods the same way
// matchMedia/AbortController do: each method is a native_function_value.
// No-op methods reuse 'Event.noop' (returns undefined); methods that must
// return a concrete value use the 'Browser.*' native family dispatched below.

const browser_api_noop = 'Event.noop'

// console: every method is a no-op that returns undefined, so logging never
// aborts the surrounding script.
fn console_object_value() Value {
	mut f := map[string]Value{}
	for method in ['log', 'info', 'warn', 'error', 'debug', 'trace', 'assert', 'dir', 'table',
		'group', 'groupCollapsed', 'groupEnd', 'time', 'timeEnd', 'timeLog', 'count', 'countReset',
		'clear'] {
		f[method] = native_function_value(browser_api_noop, 0)
	}
	return object_value_with_text(f, 'Console')
}

fn navigator_object_value() Value {
	mut f := map[string]Value{}
	f['userAgent'] = string_value('Mozilla/5.0 (Windows NT 10.0; Win64; x64) Velobrowser/1.0')
	f['appName'] = string_value('Netscape')
	f['appVersion'] = string_value('5.0 (Windows)')
	f['platform'] = string_value('Win32')
	f['vendor'] = string_value('')
	f['product'] = string_value('Gecko')
	f['language'] = string_value('es-MX')
	f['languages'] = array_value([string_value('es-MX'), string_value('es'), string_value('en')])
	f['onLine'] = bool_value(true)
	f['cookieEnabled'] = bool_value(true)
	f['hardwareConcurrency'] = number_value(4)
	f['maxTouchPoints'] = number_value(0)
	return object_value_with_text(f, 'Navigator')
}

fn location_object_value() Value {
	mut f := map[string]Value{}
	f['href'] = string_value('about:blank')
	f['protocol'] = string_value('about:')
	f['host'] = string_value('')
	f['hostname'] = string_value('')
	f['port'] = string_value('')
	f['pathname'] = string_value('blank')
	f['search'] = string_value('')
	f['hash'] = string_value('')
	f['origin'] = string_value('null')
	f['assign'] = native_function_value(browser_api_noop, 0)
	f['replace'] = native_function_value(browser_api_noop, 0)
	f['reload'] = native_function_value(browser_api_noop, 0)
	f['toString'] = native_function_value(browser_api_noop, 0)
	return object_value_with_text(f, 'Location')
}

fn history_object_value() Value {
	mut f := map[string]Value{}
	f['length'] = number_value(1)
	f['scrollRestoration'] = string_value('auto')
	f['state'] = null_value()
	f['back'] = native_function_value(browser_api_noop, 0)
	f['forward'] = native_function_value(browser_api_noop, 0)
	f['go'] = native_function_value(browser_api_noop, 0)
	f['pushState'] = native_function_value(browser_api_noop, 0)
	f['replaceState'] = native_function_value(browser_api_noop, 0)
	return object_value_with_text(f, 'History')
}

// Web Storage stub: methods are present and callable; getItem/key return null
// (the spec value for an absent key) rather than undefined so `=== null`
// guards behave. A live persistent store is a follow-up.
fn web_storage_object_value(tag string) Value {
	mut f := map[string]Value{}
	f['length'] = number_value(0)
	f['getItem'] = native_function_value('Browser.null', 1)
	f['setItem'] = native_function_value(browser_api_noop, 2)
	f['removeItem'] = native_function_value(browser_api_noop, 1)
	f['clear'] = native_function_value(browser_api_noop, 0)
	f['key'] = native_function_value('Browser.null', 1)
	return object_value_with_text(f, tag)
}

fn crypto_object_value() Value {
	mut f := map[string]Value{}
	f['getRandomValues'] = native_function_value('Browser.identity', 1)
	f['randomUUID'] = native_function_value('Browser.uuid', 0)
	return object_value_with_text(f, 'Crypto')
}

fn performance_object_value() Value {
	mut f := map[string]Value{}
	f['now'] = native_function_value('Browser.now', 0)
	f['timeOrigin'] = number_value(0)
	f['mark'] = native_function_value(browser_api_noop, 1)
	f['measure'] = native_function_value(browser_api_noop, 1)
	return object_value_with_text(f, 'Performance')
}

// is_browser_api_native / call_browser_api_native: the 'Browser.*' native
// methods that must return a concrete value (not undefined).
fn is_browser_api_native(name string) bool {
	return name in ['Browser.now', 'Browser.uuid', 'Browser.identity', 'Browser.null',
		'Browser.false']
}

fn call_browser_api_native(name string, args []Value) Value {
	return match name {
		'Browser.now' { number_value(0) }
		'Browser.uuid' { string_value('00000000-0000-4000-8000-000000000000') }
		'Browser.identity' { if args.len > 0 { args[0] } else { undefined_value() } }
		'Browser.null' { null_value() }
		'Browser.false' { bool_value(false) }
		else { undefined_value() }
	}
}

// base64 helpers backing the global btoa/atob functions.
fn browser_btoa(input string) string {
	return base64.encode(input.bytes())
}

fn browser_atob(input string) string {
	return base64.decode(input).bytestr()
}
