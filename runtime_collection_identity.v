module veloscript_core

const collection_identity_key = '__veloscript_collection_id'

fn (mut runtime Runtime) collection_value_with_identity(value Value) Value {
	if value.kind !in [.set, .map] {
		return value
	}
	if marker := value.hidden[collection_identity_key] {
		if marker.kind == .str {
			runtime.collection_current_by_id[marker.text] = value
		}
		return value
	}
	id := runtime.runtime_identity('collection', runtime.collection_next_id)
	runtime.collection_next_id++
	mut hidden := value.hidden.clone()
	hidden[collection_identity_key] = string_value(id)
	result := value_with_own_properties(value, value.fields, hidden)
	runtime.collection_current_by_id[id] = result
	return result
}

fn collection_identity(value Value) ?string {
	marker := value.hidden[collection_identity_key] or { return none }
	if marker.kind != .str {
		return none
	}
	return marker.text
}

fn same_collection_identity(left Value, right Value) bool {
	left_id := collection_identity(left) or { return false }
	right_id := collection_identity(right) or { return false }
	return left_id == right_id
}

fn (runtime Runtime) current_collection_value(value Value) ?Value {
	id := collection_identity(value) or { return none }
	current := runtime.collection_current_by_id[id] or { return none }
	if current.kind == .set || current.kind == .map {
		return current
	}
	return none
}

fn set_value_preserve_metadata(base Value, items []Value) Value {
	return Value{
		...base
		items: items.clone()
	}
}

fn map_value_preserve_metadata(base Value, entries []Value) Value {
	return Value{
		...base
		items: entries.clone()
	}
}

fn collection_value_with_prototype(value Value, prototype Value) Value {
	has_proto := is_object_like_prototype(prototype)
	mut hidden := value.hidden.clone()
	if has_proto {
		hidden[object_prototype_storage_key] = prototype
	}
	return Value{
		...value
		hidden:       hidden
		has_proto:    has_proto
		proto_fields: if has_proto {
			inherited_fields(prototype)
		} else {
			value.proto_fields.clone()
		}
		proto_hidden: if has_proto {
			inherited_hidden(prototype)
		} else {
			value.proto_hidden.clone()
		}
	}
}

fn (mut runtime Runtime) collection_with_closure_binding(value Value, name string, bound Value) Value {
	mut items := []Value{cap: value.items.len}
	for item in value.items {
		items << runtime.value_with_closure_binding(item, name, bound)
	}
	mut result := if value.kind == .set {
		set_value_preserve_metadata(value, items)
	} else {
		map_value_preserve_metadata(value, items)
	}
	mut fields := map[string]Value{}
	for key, field in result.fields {
		fields[key] = runtime.value_with_closure_binding(field, name, bound)
	}
	mut hidden := map[string]Value{}
	for key, item in result.hidden {
		if is_internal_storage_key(key) {
			hidden[key] = item
			continue
		}
		hidden[key] = runtime.value_with_closure_binding(item, name, bound)
	}
	result.fields = fields.clone()
	result.hidden = hidden.clone()
	return result
}
