module veloscript_core

fn (mut runtime Runtime) date_value_with_identity(value Value) Value {
	if value.kind != .date {
		return value
	}
	if object_identity(value) != none {
		return value
	}
	id := runtime.runtime_identity('date', runtime.date_next_id)
	runtime.date_next_id++
	mut hidden := value.hidden.clone()
	hidden[object_identity_key] = string_value('object:Date:${id}')
	return value_with_own_properties(value, value.fields, hidden)
}

fn (mut runtime Runtime) date_value_preserve_identity(base Value, value Value) Value {
	if value.kind != .date {
		return value
	}
	id := object_identity(base) or { return runtime.date_value_with_identity(value) }
	mut hidden := value.hidden.clone()
	hidden[object_identity_key] = string_value(id)
	result := value_with_own_properties(value, value.fields, hidden)
	runtime.sync_identity_aliases(base, result)
	return result
}
