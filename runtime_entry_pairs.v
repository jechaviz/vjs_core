module veloscript_core

struct RuntimeEntryKeyValuePair {
	key   Value
	value Value
}

fn (mut runtime Runtime) iterable_entry_key_value_pair(entry Value, label string) !RuntimeEntryKeyValuePair {
	if entry.kind == .array {
		return RuntimeEntryKeyValuePair{
			key:   if entry.items.len > 0 { entry.items[0] } else { undefined_value() }
			value: if entry.items.len > 1 { entry.items[1] } else { undefined_value() }
		}
	}
	if !is_ecmascript_object_value(entry) {
		return error('${label} entry must be an object')
	}
	key := runtime.object_get_property_value(entry, '0')!
	if runtime.throwing {
		return RuntimeEntryKeyValuePair{}
	}
	value := runtime.object_get_property_value(entry, '1')!
	if runtime.throwing {
		return RuntimeEntryKeyValuePair{}
	}
	return RuntimeEntryKeyValuePair{
		key:   key
		value: value
	}
}
