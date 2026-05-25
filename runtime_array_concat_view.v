module veloscript_core

const array_concat_view_source_key = '__veloscript_concat_view_source__'

fn array_concat_view_value(source Value, length int) Value {
	base := array_value_preserve_metadata_with_length(array_value_owned([]), [], length)
	mut hidden := base.hidden.clone()
	hidden[array_concat_view_source_key] = source
	return value_with_own_properties(base, base.fields, hidden)
}

fn array_concat_view_source(base Value) ?Value {
	source := base.hidden[array_concat_view_source_key] or { return none }
	return source
}

fn array_index_value(base Value, index int) Value {
	if index < 0 {
		return undefined_value()
	}
	if array_index_is_materialized(base, index) {
		return base.items[index]
	}
	if source := array_concat_view_source(base) {
		if index >= array_logical_length(base) {
			return undefined_value()
		}
		if is_typed_array_value(source) {
			return typed_array_index_value(source, index)
		}
		if source.kind == .array {
			return array_index_value(source, index)
		}
		return object_property_lookup(source, index.str())
	}
	key := index.str()
	if value := base.fields[key] {
		return value
	}
	if value := base.hidden[key] {
		return value
	}
	if value := base.proto_fields[key] {
		return value
	}
	if value := base.proto_hidden[key] {
		return value
	}
	if proto := base.proto_hidden[array_indexed_prototype_storage_key] {
		if proto.kind == .array && array_has_index_property(proto, index) {
			return array_index_value(proto, index)
		}
	}
	return undefined_value()
}

fn array_has_index_property(base Value, index int) bool {
	if index < 0 {
		return false
	}
	if array_index_is_materialized(base, index) {
		return true
	}
	key := index.str()
	if _ := base.fields[key] {
		return true
	}
	if _ := base.hidden[key] {
		return true
	}
	if _ := base.proto_fields[key] {
		return true
	}
	if _ := base.proto_hidden[key] {
		return true
	}
	if proto := base.proto_hidden[array_indexed_prototype_storage_key] {
		return proto.kind == .array && array_has_index_property(proto, index)
	}
	return false
}
