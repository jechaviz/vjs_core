module veloscript_core

import strings

fn array_join_text(items []Value, separator string) string {
	if items.len == 0 {
		return ''
	}
	mut out := strings.new_builder(runtime_join_builder_capacity(items.len, separator.len, 0))
	for index, item in items {
		if index > 0 {
			out.write_string(separator)
		}
		out.write_string(array_join_item_text(item))
	}
	return out.str()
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

fn (mut runtime Runtime) array_join_separator_value(value Value) !string {
	if value.kind == .undefined {
		return ','
	}
	return runtime.to_js_string_value(value)
}

fn (mut runtime Runtime) array_join_item_value(value Value) !string {
	if value.is_nullish() {
		return ''
	}
	return runtime.to_js_string_value(value)
}
