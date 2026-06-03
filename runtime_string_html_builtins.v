module veloscript_core

fn string_html_method_names() []string {
	return ['anchor', 'big', 'blink', 'bold', 'fixed', 'fontcolor', 'fontsize', 'italics', 'link',
		'small', 'strike', 'sub', 'sup']
}

fn string_html_method_length(name string) int {
	return match name {
		'anchor', 'fontcolor', 'fontsize', 'link' { 1 }
		else { 0 }
	}
}

fn is_string_html_method(name string) bool {
	return match name {
		'anchor', 'big', 'blink', 'bold', 'fixed', 'fontcolor', 'fontsize', 'italics', 'link',
		'small', 'strike', 'sub', 'sup' {
			true
		}
		else {
			false
		}
	}
}

fn (mut runtime Runtime) call_string_prototype_native_values(name string, receiver Value, values []Value) !Value {
	if receiver.is_nullish() {
		runtime.throwing = true
		runtime.throw_value = error_object_value('TypeError',
			string_value('String.prototype.${name} receiver is not object coercible'))
		return undefined_value()
	}
	if name == 'toString' || name == 'valueOf' {
		return runtime.string_prototype_receiver_value(name, receiver)!
	}
	text := runtime.to_js_string_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	if name == 'Symbol.iterator' {
		return runtime.iterator_object_from_items(string_iterator_items(text))
	}
	return runtime.call_string_prototype_value_method(name, text, values)
}

fn (mut runtime Runtime) string_prototype_receiver_value(name string, receiver Value) !Value {
	if receiver.kind == .str {
		return receiver
	}
	if receiver.kind == .object && receiver.text == 'String' {
		value := object_property_lookup(receiver, 'value')
		if value.kind == .str {
			return value
		}
	}
	return runtime.throw_type_error('String.prototype.${name} receiver is not a String')
}

fn (mut runtime Runtime) string_html_value(name string, text string, values []Value) !Value {
	return match name {
		'anchor' { string_value('<a name="${runtime.html_attr_value(values)!}">${text}</a>') }
		'big' { string_value('<big>${text}</big>') }
		'blink' { string_value('<blink>${text}</blink>') }
		'bold' { string_value('<b>${text}</b>') }
		'fixed' { string_value('<tt>${text}</tt>') }
		'fontcolor' { string_value('<font color="${runtime.html_attr_value(values)!}">${text}</font>') }
		'fontsize' { string_value('<font size="${runtime.html_attr_value(values)!}">${text}</font>') }
		'italics' { string_value('<i>${text}</i>') }
		'link' { string_value('<a href="${runtime.html_attr_value(values)!}">${text}</a>') }
		'small' { string_value('<small>${text}</small>') }
		'strike' { string_value('<strike>${text}</strike>') }
		'sub' { string_value('<sub>${text}</sub>') }
		'sup' { string_value('<sup>${text}</sup>') }
		else { error('unsupported String.prototype.${name}') }
	}
}

fn (mut runtime Runtime) html_attr_value(values []Value) !string {
	value := if values.len > 0 { runtime.to_js_string_value(values[0])! } else { 'undefined' }
	if runtime.throwing {
		return ''
	}
	return value.replace('"', '&quot;')
}
