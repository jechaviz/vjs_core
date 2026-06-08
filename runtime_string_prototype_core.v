module veloscript_core

fn builtin_string_prototype_object() Value {
	mut hidden := map[string]Value{}
	hidden['constructor'] = global_native_function('String')
	for method in string_prototype_method_names() {
		hidden[method] = string_prototype_native_function(method,
			string_prototype_method_length(method))
	}
	hidden[property_key(symbol_iterator_value())] =
		string_prototype_native_function('Symbol.iterator', 0)
	return builtin_object_with_identity({}, hidden, 'String', 'String.prototype')
}

fn builtin_string_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'String', 'String.prototype')
}

fn string_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'String' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:String.prototype' || identity == 'object:other.String.prototype'
}

fn string_prototype_reference_property_value_for_value(value Value, key string) Value {
	if key == 'constructor' {
		identity := object_identity(value) or { '' }
		if identity == 'object:other.String.prototype' {
			return value_with_realm(global_native_function('String'), other_realm_name)
		}
		return global_native_function('String')
	}
	return string_prototype_reference_property_value(key)
}

fn string_prototype_reference_property_value(key string) Value {
	if key == property_key(symbol_iterator_value()) {
		return string_prototype_native_function('Symbol.iterator', 0)
	}
	return string_prototype_member_value(key)
}

fn string_prototype_reference_has_property(key string) bool {
	return key == 'constructor' || string_prototype_reference_property_value(key).kind != .undefined
}

fn string_prototype_member_value(name string) Value {
	if is_string_prototype_method_name(name) {
		return string_prototype_native_function(name, string_prototype_method_length(name))
	}
	return undefined_value()
}

fn string_prototype_native_function(name string, length int) Value {
	native_name := string_prototype_native_name(name)
	return function_with_metadata(native_function_value('String.prototype.${native_name}', 0),
		string_prototype_display_name(name), length)
}

fn string_prototype_method_names() []string {
	mut names := [
		'charAt',
		'charCodeAt',
		'codePointAt',
		'at',
		'indexOf',
		'lastIndexOf',
		'includes',
		'startsWith',
		'endsWith',
		'slice',
		'substr',
		'substring',
		'localeCompare',
		'split',
		'repeat',
		'padStart',
		'padEnd',
		'replaceAll',
		'match',
		'matchAll',
		'search',
		'replace',
		'concat',
		'toString',
		'valueOf',
		'trim',
		'trimStart',
		'trimLeft',
		'trimEnd',
		'trimRight',
		'toLowerCase',
		'toLocaleLowerCase',
		'toUpperCase',
		'toLocaleUpperCase',
		'isWellFormed',
		'toWellFormed',
	]
	names << string_html_method_names()
	return names
}

fn is_string_prototype_method_name(name string) bool {
	if is_string_html_method(name) {
		return true
	}
	return match name {
		'at', 'charAt', 'charCodeAt', 'codePointAt', 'concat', 'endsWith', 'includes', 'indexOf',
		'isWellFormed', 'lastIndexOf', 'localeCompare', 'match', 'matchAll', 'padEnd', 'padStart',
		'repeat', 'replace', 'replaceAll', 'search', 'slice', 'split', 'startsWith', 'substr',
		'substring', 'toLocaleLowerCase', 'toLocaleUpperCase', 'toLowerCase', 'toString',
		'toUpperCase', 'toWellFormed', 'trim', 'trimEnd', 'trimLeft', 'trimRight', 'trimStart',
		'valueOf' {
			true
		}
		else {
			false
		}
	}
}

fn string_prototype_method_length(name string) int {
	if is_string_html_method(name) {
		return string_html_method_length(name)
	}
	return match name {
		'slice', 'substr', 'substring', 'split', 'replace', 'replaceAll' {
			2
		}
		'charAt', 'charCodeAt', 'codePointAt', 'at', 'indexOf', 'lastIndexOf', 'includes',
		'startsWith', 'endsWith', 'localeCompare', 'repeat', 'padStart', 'padEnd', 'match',
		'matchAll', 'search', 'concat' {
			1
		}
		else {
			0
		}
	}
}

fn string_prototype_native_name(name string) string {
	return match name {
		'trimLeft' { 'trimStart' }
		'trimRight' { 'trimEnd' }
		else { name }
	}
}

fn string_prototype_display_name(name string) string {
	if name == 'Symbol.iterator' {
		return '[Symbol.iterator]'
	}
	return string_prototype_native_name(name)
}
