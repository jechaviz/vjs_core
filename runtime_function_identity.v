module veloscript_core

const function_identity_key = '__veloscript_function_id'

fn (mut runtime Runtime) function_value_with_identity(value Value) Value {
	if value.kind != .func {
		return value
	}
	if _ := value.hidden[function_identity_key] {
		return value
	}
	id := 'function:${runtime.function_next_id}'
	runtime.function_next_id++
	mut hidden := value.hidden.clone()
	hidden[function_identity_key] = string_value(id)
	return value_with_own_properties(value, value.fields, hidden)
}

fn function_identity(value Value) ?string {
	marker := value.hidden[function_identity_key] or { return none }
	if marker.kind != .str {
		return none
	}
	return marker.text
}

fn same_function_identity(left Value, right Value) bool {
	left_id := function_identity(left) or { return false }
	right_id := function_identity(right) or { return false }
	return left_id == right_id
}
