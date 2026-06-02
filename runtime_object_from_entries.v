module veloscript_core

struct ObjectFromEntriesPair {
	key   Value
	value Value
}

fn (mut runtime Runtime) object_from_entries_values(values []Value) !Value {
	if values.len == 0 {
		return error('Object.fromEntries requires an argument')
	}
	mut fields := map[string]Value{}
	mut hidden := map[string]Value{}
	for entry in runtime.iterable_items_value(values[0])! {
		pair := runtime.object_from_entries_pair(entry)!
		if runtime.throwing {
			return undefined_value()
		}
		key := runtime.property_key_value(pair.key)!
		if runtime.throwing {
			return undefined_value()
		}
		existed := key in fields
		append_property_order(mut hidden, key, existed)
		fields[key] = pair.value
	}
	return object_value_with_hidden(fields, hidden, '')
}

fn (mut runtime Runtime) object_from_entries_pair(entry Value) !ObjectFromEntriesPair {
	if entry.kind == .array {
		if entry.items.len < 2 {
			return error('Object.fromEntries entry must be a pair')
		}
		return ObjectFromEntriesPair{
			key:   entry.items[0]
			value: entry.items[1]
		}
	}
	if !is_ecmascript_object_value(entry) {
		return error('Object.fromEntries entry must be an object')
	}
	key := runtime.object_get_property_value(entry, '0')!
	if runtime.throwing {
		return ObjectFromEntriesPair{}
	}
	value := runtime.object_get_property_value(entry, '1')!
	if runtime.throwing {
		return ObjectFromEntriesPair{}
	}
	return ObjectFromEntriesPair{
		key:   key
		value: value
	}
}
