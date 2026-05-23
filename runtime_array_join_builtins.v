module veloscript_core

fn array_join_separator(value Value) string {
	if value.kind == .undefined {
		return ','
	}
	return value.display()
}

fn array_join_text(items []Value, separator string) string {
	if items.len == 0 {
		return ''
	}
	mut out := ''
	for index, item in items {
		if index > 0 {
			out += separator
		}
		out += array_join_item_text(item)
	}
	return out
}

fn array_join_value(base Value, separator string) string {
	length := array_logical_length(base)
	if length == 0 {
		return ''
	}
	mut out := ''
	for index in 0 .. length {
		if index > 0 {
			out += separator
		}
		out += array_join_item_text(array_index_value(base, index))
	}
	return out
}

fn array_join_item_text(value Value) string {
	return match value.kind {
		.undefined, .null {
			''
		}
		.array {
			array_join_text(value.items, ',')
		}
		else {
			value.display()
		}
	}
}

fn (mut runtime Runtime) array_to_locale_string(items []Value) !string {
	if items.len == 0 {
		return ''
	}
	mut out := ''
	for index, item in items {
		if index > 0 {
			out += ','
		}
		if item.is_nullish() {
			continue
		}
		if item.kind == .array {
			out += runtime.array_to_locale_string(item.items)!
			continue
		}
		method := object_property_lookup(item, 'toLocaleString')
		if is_callable(method) {
			out += runtime.call_callable_value(method, [], item)!.display()
		} else if method.kind == .undefined {
			out += item.display()
		} else {
			return error('Array.toLocaleString element method must be callable')
		}
	}
	return out
}
