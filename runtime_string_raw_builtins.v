module veloscript_core

fn string_raw_values(values []Value) !Value {
	if values.len == 0 {
		return string_value('')
	}
	raw := raw_template_segments(values[0])!
	mut out := ''
	for index, segment in raw {
		out += segment.display()
		if index + 1 < values.len {
			out += values[index + 1].display()
		}
	}
	return string_value(out)
}

fn raw_template_segments(template Value) ![]Value {
	raw := match template.kind {
		.object, .array, .func, .native_func {
			object_property_lookup(template, 'raw')
		}
		else {
			return error('String.raw template must be object coercible')
		}
	}

	return match raw.kind {
		.array {
			raw.items.clone()
		}
		.str {
			string_iterator_items(raw.text)
		}
		else {
			error('String.raw raw property must be array-like')
		}
	}
}
