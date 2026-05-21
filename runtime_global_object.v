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
		'Object':               builtin_object_object()
		'Array':                builtin_array_object()
		'Math':                 builtin_math_object()
		'JSON':                 builtin_json_object()
		'Reflect':              builtin_reflect_object()
		'Number':               builtin_number_object()
		'BigInt':               builtin_bigint_object()
		'String':               builtin_string_object()
		'Symbol':               builtin_symbol_object()
		'Boolean':              global_native_function('Boolean')
		'ArrayBuffer':          builtin_array_buffer_constructor()
		'DataView':             builtin_data_view_constructor()
		'Int8Array':            builtin_typed_array_constructor('Int8Array')
		'Uint8Array':           builtin_typed_array_constructor('Uint8Array')
		'Int16Array':           builtin_typed_array_constructor('Int16Array')
		'Uint16Array':          builtin_typed_array_constructor('Uint16Array')
		'Int32Array':           builtin_typed_array_constructor('Int32Array')
		'Uint32Array':          builtin_typed_array_constructor('Uint32Array')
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
		'Error':                builtin_error_constructor()
		'EvalError':            global_native_function('EvalError')
		'RangeError':           global_native_function('RangeError')
		'ReferenceError':       global_native_function('ReferenceError')
		'SyntaxError':          global_native_function('SyntaxError')
		'TypeError':            global_native_function('TypeError')
		'URIError':             global_native_function('URIError')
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
		'undefined':            undefined_value()
		'NaN':                  nan_value()
		'Infinity':             positive_infinity_value()
		'null':                 null_value()
		'true':                 bool_value(true)
		'false':                bool_value(false)
	}
}

fn builtin_document_object(dom DomSnapshot) Value {
	return object_value({
		'title': string_value(dom.title)
	})
}
