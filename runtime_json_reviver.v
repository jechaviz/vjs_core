module veloscript_core

const json_parse_source_prefix = '__veloscript_json_parse_source__:'

struct JsonReviveResult {
	keep  bool
	value Value
}

fn json_parse_source_key(key string) string {
	return json_parse_source_prefix + key
}

fn (mut runtime Runtime) json_parse_values(values []Value) !Value {
	input := if values.len > 0 { values[0] } else { undefined_value() }
	text := runtime.to_js_string_value(input)!
	if runtime.throwing {
		return undefined_value()
	}
	parsed := parse_json_value_with_source(text) or {
		return runtime.throw_syntax_error('JSON.parse ${err.msg()}')
	}
	reviver := if values.len > 1 { values[1] } else { undefined_value() }
	if !is_callable(reviver) {
		return parsed.value
	}
	root := object_value_with_hidden({
		'': parsed.value
	}, {
		json_parse_source_key(''): string_value(parsed.source)
	}, '')
	result := runtime.json_internalize_property(root, '', reviver)!
	if runtime.throwing || !result.keep {
		return undefined_value()
	}
	return result.value
}

fn (mut runtime Runtime) json_internalize_property(holder Value, key string, reviver Value) !JsonReviveResult {
	mut value := json_holder_property_value(holder, key)
	source := json_holder_source(holder, key)
	if value.kind == .object {
		value = runtime.json_internalize_object(value, reviver)!
		if runtime.throwing {
			return JsonReviveResult{}
		}
	} else if value.kind == .array {
		value = runtime.json_internalize_array(value, reviver)!
		if runtime.throwing {
			return JsonReviveResult{}
		}
	}
	revived := runtime.call_callable_value_preserving_this_update(reviver, json_reviver_args(key,
		value, source), holder)!
	if runtime.throwing {
		return JsonReviveResult{}
	}
	if revived.kind == .undefined {
		return JsonReviveResult{}
	}
	return JsonReviveResult{
		keep:  true
		value: revived
	}
}

fn (mut runtime Runtime) json_internalize_object(value Value, reviver Value) !Value {
	mut fields := value.fields.clone()
	mut hidden := value.hidden.clone()
	keys := fields.keys()
	for key in keys {
		holder := value_with_own_properties(value, fields, hidden)
		result := runtime.json_internalize_property(holder, key, reviver)!
		if runtime.throwing {
			return value
		}
		if result.keep {
			fields[key] = result.value
		} else {
			fields.delete(key)
			hidden.delete(json_parse_source_key(key))
		}
	}
	return value_with_own_properties(value, fields, hidden)
}

fn (mut runtime Runtime) json_internalize_array(value Value, reviver Value) !Value {
	mut items := value.items.clone()
	mut hidden := value.hidden.clone()
	for index in 0 .. items.len {
		holder := json_array_with_items_hidden(value, items, hidden)
		result := runtime.json_internalize_property(holder, index.str(), reviver)!
		if runtime.throwing {
			return value
		}
		if result.keep {
			items[index] = result.value
			hidden.delete(array_hole_storage_key(index))
		} else {
			items[index] = undefined_value()
			hidden[array_hole_storage_key(index)] = bool_value(true)
			hidden.delete(json_parse_source_key(index.str()))
		}
	}
	return json_array_with_items_hidden(value, items, hidden)
}

fn json_array_with_items_hidden(base Value, items []Value, hidden map[string]Value) Value {
	mut out := array_value_preserve_metadata(base, items)
	out.hidden = hidden.clone()
	return out
}

fn json_holder_property_value(holder Value, key string) Value {
	if holder.kind == .array && is_array_index_property_key(key) {
		index := key.int()
		if index >= 0 && index < holder.items.len && !array_index_is_hole(holder, index) {
			return holder.items[index]
		}
		return undefined_value()
	}
	return holder.fields[key] or { undefined_value() }
}

fn json_holder_source(holder Value, key string) string {
	source := holder.hidden[json_parse_source_key(key)] or { return '' }
	if source.kind == .str {
		return source.text
	}
	return ''
}

fn json_reviver_args(key string, value Value, source string) []Value {
	mut args := [
		string_value(key),
		value,
	]
	if json_reviver_value_gets_context(value) {
		args << object_value({
			'source': string_value(source)
		})
	}
	return args
}

fn json_reviver_value_gets_context(value Value) bool {
	return value.kind in [.null, .boolean, .number, .str]
}
