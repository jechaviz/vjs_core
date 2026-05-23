module veloscript_core

const array_length_storage_key = '__veloscript_array_length__'

fn (runtime Runtime) current_array_prototype() Value {
	array_ctor := runtime.lookup('Array') or { return builtin_array_prototype_object() }
	prototype := object_property_lookup(array_ctor, 'prototype')
	if prototype.kind == .object {
		return prototype
	}
	return builtin_array_prototype_object()
}

fn (runtime Runtime) array_value(items []Value) Value {
	return array_value_with_prototype(items, runtime.current_array_prototype())
}

fn (runtime Runtime) array_value_with_length(items []Value, length int) Value {
	return array_value_preserve_metadata_with_length(runtime.array_value(items), items, length)
}

fn array_value_with_prototype(items []Value, prototype Value) Value {
	return Value{
		kind:         .array
		has_proto:    prototype.kind == .object
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        items.clone()
	}
}

fn array_value_preserve_metadata_with_length(base Value, items []Value, length int) Value {
	updated := array_value_preserve_metadata(base, items)
	mut hidden := updated.hidden.clone()
	if length == items.len {
		hidden.delete(array_length_storage_key)
	} else {
		hidden[array_length_storage_key] = number_value(length)
	}
	return value_with_own_properties(updated, updated.fields, hidden)
}

fn array_logical_length(base Value) int {
	stored := base.hidden[array_length_storage_key] or { return base.items.len }
	if stored.kind != .number || stored.number < 0 {
		return base.items.len
	}
	return int(stored.number)
}
