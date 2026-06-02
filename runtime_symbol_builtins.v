module veloscript_core

fn symbol_member_value(name string, base Value) Value {
	return match name {
		'description' { symbol_description_value(base) }
		else { undefined_value() }
	}
}

fn call_symbol_member(name string, base Value) !Value {
	return match name {
		'toString' { string_value(symbol_to_string_text(base)) }
		'valueOf' { base }
		else { error('unsupported Symbol.prototype.${name}') }
	}
}

fn (mut runtime Runtime) call_symbol_prototype_native_values(name string, receiver Value) !Value {
	symbol := symbol_this_value(receiver) or {
		return runtime.throw_type_error('Symbol.prototype.${name} receiver is not a Symbol')
	}
	return call_symbol_member(name, symbol)
}

fn symbol_this_value(receiver Value) ?Value {
	if receiver.kind == .symbol {
		return receiver
	}
	if receiver.kind == .object && receiver.text == 'Symbol' {
		value := object_property_lookup(receiver, 'value')
		if value.kind == .symbol {
			return value
		}
	}
	return none
}

fn symbol_to_string_text(value Value) string {
	return 'Symbol(${symbol_description_text(value)})'
}

fn symbol_description_text(value Value) string {
	description := symbol_user_description(value)
	if description.found {
		return description.text
	}
	if value.text == symbol_iterator_key {
		return 'Symbol.iterator'
	}
	if value.text == symbol_async_iterator_key {
		return 'Symbol.asyncIterator'
	}
	if value.text == symbol_has_instance_key {
		return 'Symbol.hasInstance'
	}
	if value.text == symbol_is_concat_spreadable_key {
		return 'Symbol.isConcatSpreadable'
	}
	if value.text == symbol_match_key {
		return 'Symbol.match'
	}
	if value.text == symbol_match_all_key {
		return 'Symbol.matchAll'
	}
	if value.text == symbol_replace_key {
		return 'Symbol.replace'
	}
	if value.text == symbol_search_key {
		return 'Symbol.search'
	}
	if value.text == symbol_split_key {
		return 'Symbol.split'
	}
	if value.text == symbol_to_primitive_key {
		return 'Symbol.toPrimitive'
	}
	if value.text == symbol_to_string_tag_key {
		return 'Symbol.toStringTag'
	}
	if value.text == symbol_unscopables_key {
		return 'Symbol.unscopables'
	}
	if value.text == symbol_dispose_key {
		return 'Symbol.dispose'
	}
	if value.text == symbol_async_dispose_key {
		return 'Symbol.asyncDispose'
	}
	if value.text.starts_with(symbol_registry_prefix) {
		return value.text[symbol_registry_prefix.len..]
	}
	return value.text
}

fn symbol_description_value(value Value) Value {
	description := symbol_user_description(value)
	if description.found {
		if description.has_description {
			return string_value(description.text)
		}
		return undefined_value()
	}
	return string_value(symbol_description_text(value))
}

struct SymbolUserDescription {
	found           bool
	has_description bool
	text            string
}

fn symbol_user_description(value Value) SymbolUserDescription {
	if !value.text.starts_with(symbol_user_prefix) {
		return SymbolUserDescription{}
	}
	id_end := value.text.index_after(':', symbol_user_prefix.len) or {
		return SymbolUserDescription{}
	}
	marker_end := value.text.index_after(':', id_end + 1) or {
		return SymbolUserDescription{
			found:           true
			has_description: true
			text:            value.text[id_end + 1..]
		}
	}
	marker := value.text[id_end + 1..marker_end]
	if marker == symbol_user_description_some_marker
		|| marker == symbol_user_description_none_marker {
		return SymbolUserDescription{
			found:           true
			has_description: marker == symbol_user_description_some_marker
			text:            value.text[marker_end + 1..]
		}
	}
	return SymbolUserDescription{
		found:           true
		has_description: true
		text:            value.text[id_end + 1..]
	}
}
