module veloscript_core

const array_buffer_identity_key = '__veloscript_array_buffer_id'

fn (mut runtime Runtime) array_buffer_value_with_identity(value Value) Value {
	if marker := value.hidden[array_buffer_identity_key] {
		if marker.kind == .str {
			runtime.array_buffer_current_by_id[marker.text] = value
		}
		return value
	}
	runtime.array_buffer_next_id++
	mut hidden := value.hidden.clone()
	id := runtime.array_buffer_next_id.str()
	hidden[array_buffer_identity_key] = string_value(id)
	result := value_with_own_properties(value, value.fields, hidden)
	runtime.array_buffer_current_by_id[id] = result
	return result
}

fn (mut runtime Runtime) array_buffer_value_preserve_identity(base Value, value Value) Value {
	id := array_buffer_identity(base) or { return runtime.array_buffer_value_with_identity(value) }
	mut hidden := value.hidden.clone()
	hidden[array_buffer_identity_key] = string_value(id)
	result := value_with_own_properties(value, value.fields, hidden)
	runtime.array_buffer_current_by_id[id] = result
	return result
}

fn (runtime Runtime) current_array_buffer_value(value Value) Value {
	id := array_buffer_identity(value) or { return value }
	current := runtime.array_buffer_current_by_id[id] or { return value }
	if is_array_buffer_value(current) {
		return current
	}
	return value
}

fn array_buffer_identity(value Value) ?string {
	marker := value.hidden[array_buffer_identity_key] or { return none }
	if marker.kind != .str {
		return none
	}
	return marker.text
}

fn same_array_buffer_identity(left Value, right Value) bool {
	left_id := array_buffer_identity(left) or { return false }
	right_id := array_buffer_identity(right) or { return false }
	return left_id == right_id
}

fn (mut runtime Runtime) detach_array_buffer_value(value Value) {
	runtime.array_buffer_detach_epoch++
	id := array_buffer_identity(value) or { return }
	runtime.array_buffer_detached_ids[id] = true
}

fn (runtime Runtime) array_buffer_is_detached(value Value) bool {
	if array_buffer_detached(value) {
		return true
	}
	id := array_buffer_identity(value) or { return false }
	return runtime.array_buffer_detached_ids[id] or { false }
}
