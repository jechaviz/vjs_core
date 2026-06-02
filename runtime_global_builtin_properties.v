module veloscript_core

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
	'import',
	'eval',
	'undefined',
	'NaN',
	'Infinity',
	'null',
	'true',
	'false',
	'$262',
]

fn is_global_builtin_property_name(name string) bool {
	return name in global_builtin_property_names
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
	if !is_runtime_global_object(base) {
		return
	}
	for key in global_builtin_property_names {
		if lazy_own_property_deleted(base, key) {
			continue
		}
		append_missing_property_name(mut keys, key)
	}
}
