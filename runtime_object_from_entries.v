module veloscript_core

fn (mut runtime Runtime) object_from_entries_values(values []Value) !Value {
	if values.len == 0 {
		return error('Object.fromEntries requires an argument')
	}
	mut fields := map[string]Value{}
	mut hidden := map[string]Value{}
	for entry in runtime.iterable_items_value(values[0])! {
		pair := runtime.iterable_entry_key_value_pair(entry, 'Object.fromEntries')!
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
