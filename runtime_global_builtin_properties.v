module vjs_core

const global_builtin_property_names = [
	'document',
	'Function',
	'Object',
	'Array',
	'Math',
	'JSON',
	'Reflect',
	'Atomics',
	'Number',
	'BigInt',
	'String',
	'Symbol',
	'Boolean',
	'ArrayBuffer',
	'SharedArrayBuffer',
	'DataView',
	'Int8Array',
	'Uint8Array',
	'Uint8ClampedArray',
	'Int16Array',
	'Uint16Array',
	'Int32Array',
	'Uint32Array',
	'BigInt64Array',
	'BigUint64Array',
	'Float16Array',
	'Float32Array',
	'Float64Array',
	'Set',
	'Map',
	'WeakSet',
	'WeakMap',
	'WeakRef',
	'FinalizationRegistry',
	'Promise',
	'Proxy',
	'Iterator',
	'Temporal',
	'DisposableStack',
	'AsyncDisposableStack',
	'Error',
	'AggregateError',
	'EvalError',
	'RangeError',
	'ReferenceError',
	'SyntaxError',
	'TypeError',
	'URIError',
	'SuppressedError',
	'Date',
	'RegExp',
	'parseInt',
	'parseFloat',
	'isNaN',
	'isFinite',
	'encodeURI',
	'decodeURI',
	'encodeURIComponent',
	'decodeURIComponent',
	'escape',
	'unescape',
	'setTimeout',
	'setInterval',
	'matchMedia',
	'getComputedStyle',
	'queueMicrotask',
	'structuredClone',
	'fetch',
	'import',
	'eval',
	'console',
	'navigator',
	'location',
	'history',
	'localStorage',
	'sessionStorage',
	'crypto',
	'performance',
	'clearTimeout',
	'clearInterval',
	'requestAnimationFrame',
	'cancelAnimationFrame',
	'btoa',
	'atob',
	'alert',
	'confirm',
	'prompt',
	'undefined',
	'NaN',
	'Infinity',
	'null',
	'true',
	'false',
	'$262',
]

const global_readonly_constant_property_names = ['Infinity', 'NaN', 'undefined']

fn is_global_builtin_property_name(name string) bool {
	return name in global_builtin_property_names || is_web_platform_constructor_name(name)
}

fn is_readonly_global_constant_property_name(name string) bool {
	return name in global_readonly_constant_property_names
}

fn global_object_lazy_builtin_property_exists(base Value, key string) bool {
	return is_runtime_global_object(base) && is_global_builtin_property_name(key)
		&& !lazy_own_property_deleted(base, key)
}

fn global_object_lazy_own_property(base Value, key string) OwnProperty {
	if !global_object_lazy_builtin_property_exists(base, key) {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        global_binding_marker_value(key)
		writable:     property_descriptor_writable(base, key)
		enumerable:   property_descriptor_enumerable(base, key, false)
		configurable: property_descriptor_configurable(base, key, true)
	}
}

fn global_object_assignment_prefers_hidden(base Value, key string) bool {
	return is_runtime_global_object(base) && is_global_builtin_property_name(key)
		&& key !in base.fields
}

fn append_global_builtin_property_names(base Value, mut keys []string) {
	mut index := property_key_index_for(keys)
	append_global_builtin_property_names_indexed(base, mut keys, mut index)
}

fn append_global_builtin_property_names_indexed(base Value, mut keys []string, mut index map[string]bool) {
	if !is_runtime_global_object(base) {
		return
	}
	for key in global_builtin_property_names {
		if lazy_own_property_deleted(base, key) {
			continue
		}
		append_unique_property_key(mut keys, key, mut index)
	}
	for key in web_platform_constructor_names {
		if lazy_own_property_deleted(base, key) {
			continue
		}
		append_unique_property_key(mut keys, key, mut index)
	}
}
