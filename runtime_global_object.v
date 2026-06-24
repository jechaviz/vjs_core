module vjs_core

const global_binding_marker_text = '__veloscript_global_binding__'
const cached_global_binding_marker_value = Value{
	kind: .object
	text: global_binding_marker_text
}

fn builtin_global_scope_values(dom DomSnapshot) map[string]Value {
	mut values := builtin_global_values(dom)
	mut hidden := map[string]Value{}
	for alias in ['window', 'globalThis', 'this'] {
		hidden[alias] = global_binding_marker_value(alias)
	}
	hidden[object_identity_key] = string_value('object:global')
	global := object_value_with_hidden({}, hidden, 'Window')
	// matchMedia is registered as a global binding value (consumed by the lazy
	// builtin-property path, see global_builtin_property_names) rather than a
	// real field, so `window.matchMedia(q)` resolves to the native function
	// while staying non-enumerable like the other global functions.
	values['matchMedia'] = global_native_function('matchMedia')
	values['window'] = global
	values['globalThis'] = global
	values['this'] = global
	return values
}

fn global_binding_marker_value(name string) Value {
	_ = name
	return cached_global_binding_marker_value
}

fn is_global_binding_marker_value(value Value) bool {
	return value.kind == .object && value.text == global_binding_marker_text
}

fn (runtime Runtime) global_this_value() Value {
	if runtime.scopes.len > 0 {
		if value := runtime.scopes[0].values['this'] {
			return value
		}
	}
	return object_value({})
}

fn (runtime Runtime) global_scope_binding_value(name string) ?Value {
	if runtime.scopes.len == 0 {
		return none
	}
	return runtime.scopes[0].values[name] or { none }
}

fn (runtime Runtime) live_global_object_value(base Value) Value {
	if is_compact_global_object_reference(base) {
		live := runtime.global_this_value()
		if same_object_identity(base, live) && !is_compact_global_object_reference(live) {
			return live
		}
		if current := runtime.current_object_value(base) {
			if is_runtime_global_object(current) && !is_compact_global_object_reference(current) {
				return current
			}
		}
	}
	return base
}

fn (runtime Runtime) callable_this_value(value Value) Value {
	live := runtime.live_global_object_value(value)
	if is_runtime_global_object(live) {
		return global_object_reference_value(runtime.global_this_value())
	}
	return value
}

fn (runtime Runtime) global_object_data_property_value(base Value, key string) ?Value {
	live := runtime.live_global_object_value(base)
	if !is_runtime_global_object(live) {
		return none
	}
	if value := live.fields[key] {
		if is_global_binding_marker_value(value) {
			return runtime.global_scope_binding_value(key) or { undefined_value() }
		}
		return runtime.live_identity_value(value)
	}
	if value := live.hidden[key] {
		if is_global_binding_marker_value(value) {
			return runtime.global_scope_binding_value(key) or { undefined_value() }
		}
		return runtime.live_identity_value(value)
	}
	if global_object_lazy_builtin_property_exists(live, key) {
		return runtime.global_scope_binding_value(key) or { undefined_value() }
	}
	return none
}

fn (runtime Runtime) global_object_own_property(base Value, key string) ?OwnProperty {
	live := runtime.live_global_object_value(base)
	if !is_runtime_global_object(live) {
		return none
	}
	if value := live.fields[key] {
		resolved := if is_global_binding_marker_value(value) {
			runtime.global_scope_binding_value(key) or { undefined_value() }
		} else {
			runtime.live_identity_value(value)
		}
		return OwnProperty{
			exists:       true
			value:        resolved
			writable:     property_descriptor_writable(live, key)
			enumerable:   true
			configurable: property_descriptor_configurable(live, key, true)
		}
	}
	if value := live.hidden[key] {
		resolved := if is_global_binding_marker_value(value) {
			runtime.global_scope_binding_value(key) or { undefined_value() }
		} else {
			runtime.live_identity_value(value)
		}
		return OwnProperty{
			exists:       true
			value:        resolved
			writable:     property_descriptor_writable(live, key)
			enumerable:   property_descriptor_enumerable(live, key, false)
			configurable: property_descriptor_configurable(live, key, true)
		}
	}
	if global_object_lazy_builtin_property_exists(live, key) {
		return OwnProperty{
			exists:       true
			value:        runtime.global_scope_binding_value(key) or { undefined_value() }
			writable:     property_descriptor_writable(live, key)
			enumerable:   property_descriptor_enumerable(live, key, false)
			configurable: property_descriptor_configurable(live, key, true)
		}
	}
	return none
}

fn (mut runtime Runtime) sync_global_defined_property(target Value, key_value Value, descriptor Value, result Value) {
	live_target := runtime.live_global_object_value(target)
	if runtime.scopes.len == 0 || !is_runtime_global_object(live_target) {
		return
	}
	runtime.replace_global_object_aliases(result)
	if !descriptor_has_own_value(descriptor) {
		return
	}
	runtime.scopes[0].values[property_key(key_value)] = descriptor_value(descriptor, 'value')
}

fn (mut runtime Runtime) sync_global_binding_property(name string, value Value) {
	if runtime.scopes.len == 0 {
		return
	}
	if is_runtime_global_object(value) {
		runtime.track_global_object_alias(name)
		runtime.replace_global_object_aliases(runtime.live_global_object_value(value))
		return
	}
	base := runtime.scopes[0].values['this'] or { return }
	if !is_runtime_global_object(base) {
		return
	}
	mut result := base
	if sync_global_binding_property_into(mut result, name, value) {
		runtime.replace_global_object_aliases(result)
	}
}

fn (mut runtime Runtime) sync_global_nonconfigurable_binding_property(name string, value Value) {
	if runtime.scopes.len == 0 {
		return
	}
	base := runtime.scopes[0].values['this'] or { return }
	if !is_runtime_global_object(base) {
		return
	}
	mut result := base
	property_changed := sync_global_binding_property_into(mut result, name, value)
	descriptor_changed := mark_global_binding_nonconfigurable(mut result, name)
	if property_changed || descriptor_changed {
		runtime.replace_global_object_aliases(result)
	}
}

fn (mut runtime Runtime) sync_global_binding_properties(names []string, value Value) {
	if runtime.scopes.len == 0 {
		return
	}
	if names.len == 0 {
		return
	}
	if is_runtime_global_object(value) {
		for name in names {
			runtime.track_global_object_alias(name)
		}
		runtime.replace_global_object_aliases(runtime.live_global_object_value(value))
		return
	}
	base := runtime.scopes[0].values['this'] or { return }
	if !is_runtime_global_object(base) {
		return
	}
	mut result := base
	mut changed := false
	for name in names {
		changed = sync_global_binding_property_into(mut result, name, value) || changed
	}
	if changed {
		runtime.replace_global_object_aliases(result)
	}
}

fn sync_global_binding_property_into(mut result Value, name string, value Value) bool {
	if previous := result.hidden[name] {
		if is_global_binding_marker_value(previous) {
			return false
		}
		result.hidden[name] = value
		return true
	}
	if previous := result.fields[name] {
		if is_global_binding_marker_value(previous) {
			return false
		}
		result.fields[name] = value
		return true
	}
	if is_global_builtin_property_name(name) {
		deleted_key := lazy_deleted_key(name)
		if _ := result.hidden[deleted_key] {
			result.hidden.delete(deleted_key)
			return true
		}
		return false
	}
	result.fields[name] = global_binding_marker_value(name)
	return true
}

fn mark_global_binding_nonconfigurable(mut result Value, name string) bool {
	key := descriptor_configurable_key(name)
	if marker := result.hidden[key] {
		if !marker.truthy() {
			return false
		}
	}
	result.hidden[key] = bool_value(false)
	return true
}

fn (mut runtime Runtime) replace_global_object_aliases(result Value) {
	if runtime.scopes.len == 0 || !is_runtime_global_object(result) {
		return
	}
	runtime.scopes[0].values['this'] = result
	reference := runtime.global_object_alias_reference(result)
	runtime.scopes[0].values['globalThis'] = reference
	runtime.scopes[0].values['window'] = reference
	for name in runtime.global_object_aliases {
		if name in ['this', 'globalThis', 'window'] {
			continue
		}
		if value := runtime.scopes[0].values[name] {
			if is_runtime_global_object(value) {
				runtime.scopes[0].values[name] = reference
			}
		}
	}
}

fn (runtime Runtime) global_object_alias_reference(result Value) Value {
	_ = runtime
	return result
}

fn (mut runtime Runtime) track_global_object_alias(name string) {
	if name !in runtime.global_object_aliases {
		runtime.global_object_aliases << name
	}
}

fn is_runtime_global_object(value Value) bool {
	return value.kind == .object && value.text == 'Window'
}

fn is_compact_global_object_reference(value Value) bool {
	if !is_runtime_global_object(value) || value.fields.len != 0 || object_identity(value) == none {
		return false
	}
	for key, _ in value.hidden {
		if key != object_identity_key && key != binding_identity_key {
			return false
		}
	}
	return true
}

fn global_object_reference_value(value Value) Value {
	mut hidden := map[string]Value{}
	if id := object_identity(value) {
		hidden[object_identity_key] = string_value(id)
	}
	return object_value_with_hidden({}, hidden, value.text)
}

fn descriptor_has_own_value(descriptor Value) bool {
	if _ := descriptor.fields['value'] {
		return true
	}
	if _ := descriptor.hidden['value'] {
		return true
	}
	return false
}

fn builtin_global_values(dom DomSnapshot) map[string]Value {
	mut values := {
		'document':             builtin_document_object(dom)
		'Function':             builtin_function_object()
		'Object':               builtin_object_object()
		'Array':                builtin_array_object()
		'Math':                 builtin_math_object()
		'JSON':                 builtin_json_object()
		'Reflect':              builtin_reflect_object()
		'Atomics':              builtin_atomics_object()
		'Number':               builtin_number_object()
		'BigInt':               builtin_bigint_object()
		'String':               builtin_string_object()
		'Symbol':               builtin_symbol_object()
		'Boolean':              builtin_boolean_object()
		'ArrayBuffer':          builtin_array_buffer_constructor()
		'SharedArrayBuffer':    builtin_shared_array_buffer_constructor()
		'DataView':             builtin_data_view_constructor()
		'Int8Array':            builtin_typed_array_constructor('Int8Array')
		'Uint8Array':           builtin_typed_array_constructor('Uint8Array')
		'Uint8ClampedArray':    builtin_typed_array_constructor('Uint8ClampedArray')
		'Int16Array':           builtin_typed_array_constructor('Int16Array')
		'Uint16Array':          builtin_typed_array_constructor('Uint16Array')
		'Int32Array':           builtin_typed_array_constructor('Int32Array')
		'Uint32Array':          builtin_typed_array_constructor('Uint32Array')
		'BigInt64Array':        builtin_typed_array_constructor('BigInt64Array')
		'BigUint64Array':       builtin_typed_array_constructor('BigUint64Array')
		'Float16Array':         builtin_typed_array_constructor('Float16Array')
		'Float32Array':         builtin_typed_array_constructor('Float32Array')
		'Float64Array':         builtin_typed_array_constructor('Float64Array')
		'Set':                  builtin_set_constructor()
		'Map':                  builtin_map_constructor()
		'WeakSet':              builtin_weak_set_constructor()
		'WeakMap':              builtin_weak_map_constructor()
		'WeakRef':              builtin_weak_ref_constructor('WeakRef')
		'FinalizationRegistry': builtin_weak_ref_constructor('FinalizationRegistry')
		'Promise':              builtin_promise_constructor()
		'Proxy':                builtin_proxy_constructor()
		'Iterator':             builtin_iterator_constructor()
		'Temporal':             builtin_temporal_object()
		'DisposableStack':      builtin_disposable_stack_constructor('DisposableStack')
		'AsyncDisposableStack': builtin_disposable_stack_constructor('AsyncDisposableStack')
		'Error':                builtin_error_constructor()
		'AggregateError':       builtin_aggregate_error_constructor()
		'EvalError':            builtin_native_error_constructor('EvalError')
		'RangeError':           builtin_native_error_constructor('RangeError')
		'ReferenceError':       builtin_native_error_constructor('ReferenceError')
		'SyntaxError':          builtin_native_error_constructor('SyntaxError')
		'TypeError':            builtin_native_error_constructor('TypeError')
		'URIError':             builtin_native_error_constructor('URIError')
		'SuppressedError':      builtin_native_error_constructor('SuppressedError')
		'Date':                 builtin_date_constructor()
		'RegExp':               builtin_regexp_constructor()
		'parseInt':             global_native_function('parseInt')
		'parseFloat':           global_native_function('parseFloat')
		'isNaN':                global_native_function('isNaN')
		'isFinite':             global_native_function('isFinite')
		'encodeURI':            global_native_function('encodeURI')
		'decodeURI':            global_native_function('decodeURI')
		'encodeURIComponent':   global_native_function('encodeURIComponent')
		'decodeURIComponent':   global_native_function('decodeURIComponent')
		'escape':               global_native_function('escape')
		'unescape':             global_native_function('unescape')
		'setTimeout':           global_native_function('setTimeout')
		'setInterval':          global_native_function('setInterval')
		'getComputedStyle':     global_native_function('getComputedStyle')
		'queueMicrotask':       global_native_function('queueMicrotask')
		'structuredClone':      global_native_function('structuredClone')
		'fetch':                global_native_function('fetch')
		'import':               global_native_function('import')
		'eval':                 global_native_function('eval')
		'console':              console_object_value()
		'navigator':            navigator_object_value()
		'location':             location_object_value()
		'history':              history_object_value()
		'localStorage':         web_storage_object_value('Storage')
		'sessionStorage':       web_storage_object_value('Storage')
		'crypto':               crypto_object_value()
		'performance':          performance_object_value()
		'clearTimeout':         global_native_function('clearTimeout')
		'clearInterval':        global_native_function('clearInterval')
		'requestAnimationFrame': global_native_function('requestAnimationFrame')
		'cancelAnimationFrame': global_native_function('cancelAnimationFrame')
		'btoa':                 global_native_function('btoa')
		'atob':                 global_native_function('atob')
		'alert':                global_native_function('alert')
		'confirm':              global_native_function('confirm')
		'prompt':               global_native_function('prompt')
		'undefined':            undefined_value()
		'NaN':                  nan_value()
		'Infinity':             positive_infinity_value()
		'null':                 null_value()
		'true':                 bool_value(true)
		'false':                bool_value(false)
		'$262':                 builtin_262_object()
	}
	// Web API constructors (URL, *Observer, Event, AbortController, ...) are
	// dispatched by name in new_call_target but were never bound as globals, so
	// feature-detect (`typeof URL`, `'URL' in window`) failed. Register them as
	// native function values so detection passes; `new X()` still routes to the
	// stubs and a bare `X()` throws "requires 'new'".
	for name in web_platform_constructor_names {
		values[name] = web_platform_constructor_global_value(name)
	}
	return values
}

fn builtin_document_object(dom DomSnapshot) Value {
	if dom.title == '' {
		return builtin_object_with_identity({}, {}, 'Document', 'document')
	}
	return builtin_object_with_identity({}, {
		'title': string_value(dom.title)
	}, 'Document', 'document')
}

fn document_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == 'Document'
}

fn (runtime Runtime) document_object_property_value(base Value, key string) ?Value {
	if !document_object_is_lazy(base) {
		return none
	}
	if key == 'title' {
		return string_value(runtime.dom.title)
	}
	return none
}

fn builtin_262_object() Value {
	return builtin_object_with_identity({}, {
		'IsHTMLDDA':         native_function_value('Test262.IsHTMLDDA', 0)
		'createRealm':       native_function_value('Test262.createRealm', 0)
		'detachArrayBuffer': native_function_value('Test262.detachArrayBuffer', 0)
		'evalScript':        function_with_metadata(native_function_value('Test262.evalScript', 0),
			'evalScript', 1)
	}, '$262', '$262')
}

fn test262_object_is_lazy(value Value) bool {
	return value.kind == .object && value.text == '$262'
}

fn test262_object_property_value(key string) Value {
	return match key {
		'AbstractModuleSource' { builtin_abstract_module_source_constructor() }
		'agent' { builtin_262_agent_object() }
		'nativeAssert' { test262_native_assert_object() }
		else { undefined_value() }
	}
}

fn test262_object_has_property(key string) bool {
	return key in test262_object_lazy_property_names()
}

fn test262_object_lazy_property_names() []string {
	return ['AbstractModuleSource', 'agent', 'nativeAssert']
}
