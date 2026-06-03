module veloscript_core

const symbol_iterator_key = 'iterator'
const symbol_async_iterator_key = 'asyncIterator'
const symbol_has_instance_key = 'hasInstance'
const symbol_is_concat_spreadable_key = 'isConcatSpreadable'
const symbol_match_key = 'match'
const symbol_match_all_key = 'matchAll'
const symbol_replace_key = 'replace'
const symbol_search_key = 'search'
const symbol_split_key = 'split'
const symbol_species_key = 'species'
const symbol_to_primitive_key = 'toPrimitive'
const symbol_to_string_tag_key = 'toStringTag'
const symbol_unscopables_key = 'unscopables'
const symbol_dispose_key = 'dispose'
const symbol_async_dispose_key = 'asyncDispose'
const symbol_registry_prefix = 'registry:'
const symbol_user_prefix = 'user:'
const symbol_property_prefix = '__veloscript_symbol__:'
const symbol_species_property_key = '__veloscript_symbol__:species'
const symbol_user_description_none_marker = 'none'
const symbol_user_description_some_marker = 'some'

fn symbol_iterator_value() Value {
	return symbol_value(symbol_iterator_key)
}

fn symbol_async_iterator_value() Value {
	return symbol_value(symbol_async_iterator_key)
}

fn symbol_has_instance_value() Value {
	return symbol_value(symbol_has_instance_key)
}

fn symbol_is_concat_spreadable_value() Value {
	return symbol_value(symbol_is_concat_spreadable_key)
}

fn symbol_match_value() Value {
	return symbol_value(symbol_match_key)
}

fn symbol_match_all_value() Value {
	return symbol_value(symbol_match_all_key)
}

fn symbol_replace_value() Value {
	return symbol_value(symbol_replace_key)
}

fn symbol_search_value() Value {
	return symbol_value(symbol_search_key)
}

fn symbol_split_value() Value {
	return symbol_value(symbol_split_key)
}

fn symbol_species_value() Value {
	return symbol_value(symbol_species_key)
}

fn symbol_to_primitive_value() Value {
	return symbol_value(symbol_to_primitive_key)
}

fn symbol_to_string_tag_value() Value {
	return symbol_value(symbol_to_string_tag_key)
}

fn symbol_unscopables_value() Value {
	return symbol_value(symbol_unscopables_key)
}

fn symbol_dispose_value() Value {
	return symbol_value(symbol_dispose_key)
}

fn symbol_async_dispose_value() Value {
	return symbol_value(symbol_async_dispose_key)
}

fn (mut runtime Runtime) symbol_constructor_values(values []Value) !Value {
	if values.len == 0 || values[0].kind == .undefined {
		return runtime.symbol_constructor_description_value('', false)
	}
	description := runtime.to_js_string_value(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.symbol_constructor_description_value(description, true)
}

fn (mut runtime Runtime) symbol_constructor_description_value(description string, has_description bool) Value {
	runtime.symbol_counter++
	marker := if has_description {
		symbol_user_description_some_marker
	} else {
		symbol_user_description_none_marker
	}
	return symbol_value('user:${runtime.symbol_counter}:${marker}:${description}')
}

fn (mut runtime Runtime) call_symbol_static_values(name string, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return match name {
		'for' {
			key := runtime.to_js_string_value(value)!
			if runtime.throwing {
				return undefined_value()
			}
			symbol_value('${symbol_registry_prefix}${key}')
		}
		'keyFor' {
			symbol_registry_key(value)
		}
		else {
			error('unsupported Symbol.${name}')
		}
	}
}

fn symbol_registry_key(value Value) Value {
	if value.kind == .symbol && value.text.starts_with(symbol_registry_prefix) {
		return string_value(value.text[symbol_registry_prefix.len..])
	}
	return undefined_value()
}

fn is_symbol_iterator_key(value Value) bool {
	return value.kind == .symbol && value.text == symbol_iterator_key
}

fn is_symbol_split_key(value Value) bool {
	return value.kind == .symbol && value.text == symbol_split_key
}

fn property_key(value Value) string {
	if value.kind == .symbol {
		return '${symbol_property_prefix}${value.text}'
	}
	if value.kind == .number {
		return trim_number(value.number)
	}
	if key := boolean_object_property_key(value) {
		return key
	}
	if key := number_object_property_key(value) {
		return key
	}
	if key := string_object_property_key(value) {
		return key
	}
	return value.display()
}

fn is_symbol_property_key(key string) bool {
	return key.starts_with(symbol_property_prefix)
}

fn symbol_from_property_key(key string) Value {
	return symbol_value(key[symbol_property_prefix.len..])
}
