module veloscript_core

const binding_identity_key = '__veloscript_binding_id'

fn (mut runtime Runtime) next_binding_identity() string {
	id := runtime.runtime_identity('binding', runtime.binding_next_id)
	runtime.binding_next_id++
	return id
}

fn (mut runtime Runtime) bound_value_for_name_with_binding(name string, value Value, binding_id string) Value {
	reference := runtime.binding_reference_value(value)
	bound_reference := value_with_binding_identity(reference, binding_id)
	bound := runtime.value_with_closure_binding(bound_reference, name, bound_reference)
	runtime.refresh_bound_root_identity(bound)
	return bound
}

fn (mut runtime Runtime) bound_value_for_existing_name(name string, value Value, previous Value) Value {
	binding_id := binding_identity(previous) or {
		binding_identity(value) or { runtime.next_binding_identity() }
	}
	return runtime.bound_value_for_name_with_binding(name, value, binding_id)
}

fn value_with_binding_identity(value Value, binding_id string) Value {
	if binding_id == '' {
		return value
	}
	mut hidden := value.hidden.clone()
	hidden[binding_identity_key] = string_value(binding_id)
	return Value{
		...value
		hidden: hidden
	}
}

fn binding_identity(value Value) ?string {
	marker := value.hidden[binding_identity_key] or { return none }
	if marker.kind != .str {
		return none
	}
	return marker.text
}

fn same_binding_identity(left Value, right Value) bool {
	left_id := binding_identity(left) or { return false }
	right_id := binding_identity(right) or { return false }
	return left_id == right_id
}

fn binding_identity_matches_or_untracked(current Value, updated Value) bool {
	if _ := binding_identity(updated) {
		return same_binding_identity(current, updated)
	}
	return true
}
