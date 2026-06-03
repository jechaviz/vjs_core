module veloscript_core

const array_identity_key = '__veloscript_array_id'

fn (mut runtime Runtime) array_value_with_identity(value Value) Value {
	if _ := value.hidden[array_identity_key] {
		return value
	}
	id := runtime.runtime_identity('array', runtime.array_next_id)
	runtime.array_next_id++
	mut hidden := value.hidden.clone()
	hidden[array_identity_key] = string_value(id)
	return value_with_own_properties(value, value.fields, hidden)
}

fn array_identity(value Value) ?string {
	marker := value.hidden[array_identity_key] or { return none }
	if marker.kind != .str {
		return none
	}
	return marker.text
}

fn same_array_identity(left Value, right Value) bool {
	left_id := array_identity(left) or { return false }
	right_id := array_identity(right) or { return false }
	return left_id == right_id
}

fn (mut runtime Runtime) sync_array_identity_aliases(original Value, updated Value) {
	runtime.sync_identity_aliases(original, updated)
}
