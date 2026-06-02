module veloscript_core

import strings

fn (mut runtime Runtime) string_raw_values(values []Value) !Value {
	if values.len == 0 {
		return runtime.throw_type_error('String.raw template must be object coercible')
	}
	raw := raw_template_segments(values[0])!
	mut out := strings.new_builder(runtime_join_builder_capacity(raw.len, 0,
		runtime.active_string_budget_limit()))
	mut total_len := 0
	for index, segment in raw {
		part := runtime.to_js_string_value(segment)!
		if runtime.throwing {
			return undefined_value()
		}
		total_len = runtime.guard_string_append_bytes(total_len, part.len, 'String.raw')!
		out.write_string(part)
		if index + 1 < values.len {
			substitution := runtime.to_js_string_value(values[index + 1])!
			if runtime.throwing {
				return undefined_value()
			}
			total_len =
				runtime.guard_string_append_bytes(total_len, substitution.len, 'String.raw')!
			out.write_string(substitution)
		}
	}
	return string_value(out.str())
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
