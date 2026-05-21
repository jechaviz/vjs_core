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
		'document':  builtin_document_object(dom)
		'Object':    builtin_object_object()
		'Array':     builtin_array_object()
		'Math':      builtin_math_object()
		'JSON':      builtin_json_object()
		'Number':    builtin_number_object()
		'String':    builtin_string_object()
		'Boolean':   object_value({})
		'Set':       function_value_with_name(function_value([], []), 'Set')
		'Map':       function_value_with_name(function_value([], []), 'Map')
		'Promise':   function_value_with_name(function_value([], []), 'Promise')
		'Error':     function_value_with_name(function_value([], []), 'Error')
		'Date':      function_value_with_name(function_value([], []), 'Date')
		'undefined': undefined_value()
		'NaN':       nan_value()
		'Infinity':  positive_infinity_value()
		'null':      null_value()
		'true':      bool_value(true)
		'false':     bool_value(false)
	}
}

fn builtin_document_object(dom DomSnapshot) Value {
	return object_value({
		'title': string_value(dom.title)
	})
}
