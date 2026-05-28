module veloscript_core

fn (mut runtime Runtime) reflect_new_target_prototype(new_target Value, constructor_name string) !Value {
	prototype := runtime.object_get_property_value(new_target, 'prototype')!
	if prototype.kind == .object {
		return prototype
	}
	return default_realm_prototype(value_realm(new_target), constructor_name)
}

fn default_realm_prototype(realm string, constructor_name string) Value {
	if constructor_name == 'ArrayBuffer' && realm == other_realm_name {
		return other_realm_array_buffer_prototype_object()
	}
	if constructor_name == 'ArrayBuffer' {
		return builtin_array_buffer_prototype_object()
	}
	if constructor_name == 'AggregateError' && realm == other_realm_name {
		return other_realm_aggregate_error_prototype_object()
	}
	if constructor_name == 'AggregateError' {
		return aggregate_error_prototype_object()
	}
	if constructor_name == 'SuppressedError' && realm == other_realm_name {
		return other_realm_suppressed_error_prototype_object()
	}
	if constructor_name == 'SuppressedError' {
		return suppressed_error_prototype_object()
	}
	return object_value({})
}
