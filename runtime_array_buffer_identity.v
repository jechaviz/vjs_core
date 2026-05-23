module veloscript_core

const array_buffer_identity_key = '__veloscript_array_buffer_id'

fn (mut runtime Runtime) array_buffer_value_with_identity(value Value) Value {
	if _ := value.hidden[array_buffer_identity_key] {
		return value
	}
	runtime.array_buffer_next_id++
	mut hidden := value.hidden.clone()
	hidden[array_buffer_identity_key] = string_value(runtime.array_buffer_next_id.str())
	return value_with_own_properties(value, value.fields, hidden)
}

fn array_buffer_identity(value Value) ?string {
	marker := value.hidden[array_buffer_identity_key] or { return none }
	if marker.kind != .str {
		return none
	}
	return marker.text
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
