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
