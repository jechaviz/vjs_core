module veloscript_core

fn user_function_virtual_prototype_key(value Value, key string) bool {
	return value.kind == .func && key == 'prototype' && user_function_has_virtual_prototype(value)
		&& !stored_own_property_exists(value, key) && !lazy_own_property_deleted(value, key)
}

fn user_function_has_virtual_prototype(value Value) bool {
	return value.kind == .func && !is_arrow_function(value) && !is_async_function(value)
}

fn user_function_virtual_prototype_value(value Value, key string) Value {
	if !user_function_virtual_prototype_key(value, key) {
		return undefined_value()
	}
	mut hidden := {
		'constructor': value
	}
	if id := function_identity(value) {
		hidden[object_identity_key] = string_value('object:Function.prototype:${id}')
	}
	return object_value_with_prototype({}, hidden, default_realm_prototype(value_realm(value),
		'Object'), '')
}

fn user_function_virtual_prototype_own_property(value Value, key string) OwnProperty {
	prototype := user_function_virtual_prototype_value(value, key)
	if prototype.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        prototype
		writable:     true
		configurable: false
	}
}
