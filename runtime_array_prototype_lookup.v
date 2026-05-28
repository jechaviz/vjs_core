module veloscript_core

fn array_prototype_reference_is_live_default(prototype Value) bool {
	marker := prototype.hidden[array_prototype_identity_key] or { return false }
	return marker.kind == .str && marker.text == 'Array.prototype'
}

fn array_stored_prototype(base Value) ?Value {
	if prototype := base.hidden[object_prototype_storage_key] {
		if prototype.kind != .null {
			return prototype
		}
		return none
	}
	if prototype := base.proto_hidden[array_indexed_prototype_storage_key] {
		if prototype.kind != .null {
			return prototype
		}
		return none
	}
	return none
}

fn array_prototype_index_value(base Value, index int) Value {
	prototype := array_stored_prototype(base) or { return array_snapshot_index_value(base, index) }
	if array_prototype_reference_is_live_default(prototype) {
		return undefined_value()
	}
	return object_property_lookup(prototype, index.str())
}

fn array_prototype_has_index_property(base Value, index int) bool {
	prototype := array_stored_prototype(base) or {
		return array_snapshot_has_index_property(base, index)
	}
	if array_prototype_reference_is_live_default(prototype) {
		return false
	}
	return has_property(prototype, index.str())
}

fn array_snapshot_index_value(base Value, index int) Value {
	key := index.str()
	if key in base.proto_fields {
		return base.proto_fields[key]
	}
	if key in base.proto_hidden {
		return base.proto_hidden[key]
	}
	return undefined_value()
}

fn array_snapshot_has_index_property(base Value, index int) bool {
	key := index.str()
	if key in base.proto_fields {
		return true
	}
	if key in base.proto_hidden {
		return true
	}
	return false
}
