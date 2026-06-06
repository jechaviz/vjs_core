module veloscript_core

const function_identity_key = '__veloscript_function_id'

fn (mut runtime Runtime) function_value_with_identity(value Value) Value {
	base := function_value_with_default_internal_prototype(value)
	if base.kind != .func {
		return base
	}
	if id := function_identity(base) {
		if base.body.len == 0 {
			if _ := runtime.function_registry[id] {
				return base
			}
		}
		return function_value_with_self_constructor_if_stored(base)
	}
	id := runtime.runtime_identity('function', runtime.function_next_id)
	runtime.function_next_id++
	mut hidden := base.hidden.clone()
	hidden[function_identity_key] = string_value(id)
	return function_value_with_self_constructor_if_stored(value_with_own_properties(base,
		base.fields, hidden))
}

fn function_value_with_self_constructor_if_stored(value Value) Value {
	if !stored_own_property_exists(value, 'prototype') {
		return value
	}
	return function_value_with_self_constructor(value)
}

fn function_value_with_self_constructor(value Value) Value {
	prototype := object_property_lookup(value, 'prototype')
	if prototype.kind != .object || stored_own_property_exists(prototype, 'constructor') {
		return value
	}
	mut prototype_hidden := prototype.hidden.clone()
	prototype_hidden['constructor'] = value
	if object_identity(prototype) == none {
		if id := function_identity(value) {
			prototype_hidden[object_identity_key] = string_value('object:${id}.prototype')
		}
	}
	updated_prototype := value_with_own_properties(prototype, prototype.fields, prototype_hidden)
	mut hidden := value.hidden.clone()
	hidden['prototype'] = updated_prototype
	return value_with_own_properties(value, value.fields, hidden)
}

fn (mut runtime Runtime) register_function_identity_value(value Value) Value {
	result := runtime.function_value_with_identity(value)
	id := function_identity(result) or { return result }
	if result.body.len > 0 {
		runtime.function_registry[id] = result
	}
	return result
}

fn (runtime Runtime) registered_function_value(value Value) Value {
	id := function_identity(value) or { return value }
	if value.body.len > 0 {
		return value
	}
	registered := runtime.function_registry[id] or { return value }
	closure := if value.closure.len > 0 { value.closure.clone() } else { registered.closure.clone() }
	return Value{
		...registered
		closure: closure
	}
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
