module veloscript_core

struct RuntimeEntryKeyValuePair {
	key   Value
	value Value
}

fn (mut runtime Runtime) iterable_entry_key_value_pair(entry Value, label string) !RuntimeEntryKeyValuePair {
	if !is_ecmascript_object_value(entry) {
		runtime.throw_type_error('${label} entry must be an object')
		return RuntimeEntryKeyValuePair{}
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
