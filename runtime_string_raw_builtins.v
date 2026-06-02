module veloscript_core

import strings

fn (mut runtime Runtime) string_raw_values(values []Value) !Value {
	if values.len == 0 {
		return runtime.throw_type_error('String.raw template must be object coercible')
	}
	raw := runtime.string_raw_segments_object(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	length_number := runtime.array_like_length_number_value(raw)!
	if runtime.throwing {
		return undefined_value()
	}
	if length_number <= 0 {
		return string_value('')
	}
	length := int(length_number)
	runtime.guard_array_items(length, 'String.raw')!
	mut out := strings.new_builder(runtime_join_builder_capacity(length, 0,
		runtime.active_string_budget_limit()))
	mut total_len := 0
	for index in 0 .. length {
		segment := runtime.array_like_index_value(raw, index)!
		if runtime.throwing {
			return undefined_value()
		}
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

fn (mut runtime Runtime) string_raw_segments_object(template Value) !Value {
	if template.is_nullish() {
		return runtime.throw_type_error('String.raw template must be object coercible')
	}
	cooked := runtime.object_constructor_value(template)
	raw := runtime.object_get_property_value(cooked, 'raw')!
	if runtime.throwing {
		return undefined_value()
	}
	if raw.is_nullish() {
		return runtime.throw_type_error('String.raw raw property must be object coercible')
	}
	return runtime.object_constructor_value(raw)
}
