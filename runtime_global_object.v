module veloscript_core

fn builtin_global_scope_values(dom DomSnapshot) map[string]Value {
	mut values := builtin_global_values(dom)
	values['window'] = object_value_with_hidden({}, values, 'Window')
	mut global_hidden := values.clone()
	values['globalThis'] = object_value_with_hidden({}, global_hidden, 'globalThis')
	return values
}

fn builtin_global_values(dom DomSnapshot) map[string]Value {
	return {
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
		'Boolean':              global_native_function('Boolean')
		'ArrayBuffer':          builtin_array_buffer_constructor()
		'SharedArrayBuffer':    global_native_function('SharedArrayBuffer')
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
		'Set':                  function_value_with_name(function_value([], []), 'Set')
		'Map':                  builtin_map_constructor()
		'WeakSet':              function_value_with_name(function_value([], []), 'WeakSet')
		'WeakMap':              function_value_with_name(function_value([], []), 'WeakMap')
		'WeakRef':              builtin_weak_ref_constructor('WeakRef')
		'FinalizationRegistry': builtin_weak_ref_constructor('FinalizationRegistry')
		'Promise':              builtin_promise_constructor()
		'Proxy':                builtin_proxy_constructor()
		'Iterator':             builtin_iterator_constructor()
		'DisposableStack':      builtin_disposable_stack_constructor('DisposableStack')
		'AsyncDisposableStack': builtin_disposable_stack_constructor('AsyncDisposableStack')
		'Error':                builtin_error_constructor()
		'AggregateError':       global_native_function('AggregateError')
		'EvalError':            global_native_function('EvalError')
		'RangeError':           global_native_function('RangeError')
		'ReferenceError':       global_native_function('ReferenceError')
		'SyntaxError':          global_native_function('SyntaxError')
		'TypeError':            global_native_function('TypeError')
		'URIError':             global_native_function('URIError')
		'SuppressedError':      global_native_function('SuppressedError')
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
		'import':               global_native_function('import')
		'eval':                 global_native_function('eval')
		'undefined':            undefined_value()
		'NaN':                  nan_value()
		'Infinity':             positive_infinity_value()
		'null':                 null_value()
		'true':                 bool_value(true)
		'false':                bool_value(false)
		'$262':                 builtin_262_object()
	}
}

fn builtin_document_object(dom DomSnapshot) Value {
	return object_value({
		'title': string_value(dom.title)
	})
}

fn builtin_262_object() Value {
	return object_value_with_hidden({}, {
		'IsHTMLDDA':          native_function_value('Test262.IsHTMLDDA', 0)
		'createRealm':        native_function_value('Test262.createRealm', 0)
		'nativeAssert':       test262_native_assert_object()
		'nativeStringSubstr': function_with_metadata(native_function_value('Test262.nativeStringSubstr',
			0), 'nativeStringSubstr', 3)
	}, '$262')
}
