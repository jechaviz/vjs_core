module veloscript_core

const array_length_storage_key = '__veloscript_array_length__'
const array_hole_storage_prefix = '__veloscript_array_hole__:'
const array_indexed_prototype_storage_key = '__veloscript_array_indexed_prototype__'
const array_prototype_identity_key = '__veloscript_array_prototype_identity__'
const object_prototype_storage_key = '__veloscript_object_prototype__'

fn array_hole_storage_key(index int) string {
	return '${array_hole_storage_prefix}${index}'
}

fn array_index_is_hole(base Value, index int) bool {
	marker := base.hidden[array_hole_storage_key(index)] or { return false }
	return marker.truthy()
}

fn array_index_is_materialized(base Value, index int) bool {
	return index >= 0 && index < base.items.len && !array_index_is_hole(base, index)
}

fn (runtime Runtime) current_array_prototype() Value {
	array_ctor := runtime.lookup('Array') or { return builtin_array_prototype_object() }
	prototype := object_property_lookup(array_ctor, 'prototype')
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return builtin_array_prototype_object()
}

fn (mut runtime Runtime) array_value(items []Value) Value {
	return runtime.array_value_with_identity(array_value_with_prototype(runtime.array_storage_items(items),
		runtime.current_array_prototype()))
}

fn (runtime Runtime) array_storage_items(items []Value) []Value {
	mut stored := []Value{cap: items.len}
	for item in items {
		stored << runtime.array_storage_value(item)
	}
	return stored
}

fn (runtime Runtime) array_storage_value(value Value) Value {
	if is_runtime_global_object(value) {
		return global_object_reference_value(value)
	}
	return value
}

fn (mut runtime Runtime) array_value_with_length(items []Value, length int) Value {
	return array_value_preserve_metadata_with_length(runtime.array_value(items), items, length)
}

fn array_value_with_holes(base Value, holes []int) Value {
	if holes.len == 0 {
		return base
	}
	mut hidden := base.hidden.clone()
	for index in holes {
		hidden[array_hole_storage_key(index)] = bool_value(true)
	}
	return value_with_own_properties(base, base.fields, hidden)
}

fn array_value_with_prototype(items []Value, prototype Value) Value {
	return Value{
		kind:         .array
		hidden:       if is_object_like_prototype(prototype) {
			{
				object_prototype_storage_key: prototype
			}
		} else {
			map[string]Value{}
		}
		has_proto:    is_object_like_prototype(prototype)
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        items.clone()
	}
}

fn array_value_with_updated_prototype(base Value, prototype Value) Value {
	mut hidden := base.hidden.clone()
	hidden.delete(object_prototype_storage_key)
	hidden.delete(array_indexed_prototype_storage_key)
	if prototype.kind == .null {
		return Value{
			kind:       .array
			text:       base.text
			fields:     base.fields.clone()
			hidden:     hidden
			extensible: base.extensible
			sealed:     base.sealed
			frozen:     base.frozen
			items:      base.items.clone()
			flags:      base.flags
		}
	}
	hidden[object_prototype_storage_key] = prototype
	if prototype.kind == .array {
		hidden[array_indexed_prototype_storage_key] = prototype
	}
	return Value{
		kind:         .array
		text:         base.text
		fields:       base.fields.clone()
		hidden:       hidden
		has_proto:    is_object_like_prototype(prototype)
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
		items:        base.items.clone()
		flags:        base.flags
	}
}

fn array_value_preserve_metadata_with_length(base Value, items []Value, length int) Value {
	return array_value_preserve_metadata_with_length_number(base, items, f64(length))
}

fn array_value_preserve_metadata_with_length_number(base Value, items []Value, length f64) Value {
	updated := array_value_preserve_metadata(base, items)
	mut hidden := updated.hidden.clone()
	if length == f64(items.len) {
		hidden.delete(array_length_storage_key)
	} else {
		hidden[array_length_storage_key] = number_value(length)
	}
	return value_with_own_properties(updated, updated.fields, hidden)
}

fn array_value_preserve_metadata_owned_with_length_number(base Value, items []Value, length f64) Value {
	updated := array_value_preserve_metadata_owned(base, items)
	mut hidden := updated.hidden.clone()
	if length == f64(items.len) {
		hidden.delete(array_length_storage_key)
	} else {
		hidden[array_length_storage_key] = number_value(length)
	}
	return value_with_own_properties(updated, updated.fields, hidden)
}

fn set_array_logical_length(mut base Value, length int) {
	if length == base.items.len {
		base.hidden.delete(array_length_storage_key)
		return
	}
	base.hidden[array_length_storage_key] = number_value(length)
}

fn array_logical_length_number(base Value) f64 {
	if base.text == 'Arguments' {
		length := object_property_lookup(base, 'length')
		if length.kind == .number && length.number >= 0 {
			return length.number
		}
	}
	stored := base.hidden[array_length_storage_key] or { return f64(base.items.len) }
	if stored.kind != .number || stored.number < 0 {
		return f64(base.items.len)
	}
	return stored.number
}

fn array_logical_length(base Value) int {
	if base.text == 'Arguments' {
		length := object_property_lookup(base, 'length')
		if length.kind == .number && length.number >= 0 && length.number <= max_host_index_integer {
			return int(length.number)
		}
	}
	stored := base.hidden[array_length_storage_key] or { return base.items.len }
	if stored.kind != .number || stored.number < 0 || stored.number > max_host_index_integer {
		return base.items.len
	}
	return int(stored.number)
}
