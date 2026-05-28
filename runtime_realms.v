module veloscript_core

const function_realm_key = '__veloscript_function_realm'
const default_realm_name = 'default'
const other_realm_name = 'other'

fn value_realm(value Value) string {
	marker := value.hidden[function_realm_key] or { return default_realm_name }
	if marker.kind == .str {
		return marker.text
	}
	return default_realm_name
}

fn value_with_realm(base Value, realm string) Value {
	mut hidden := base.hidden.clone()
	if realm == default_realm_name {
		hidden.delete(function_realm_key)
	} else {
		hidden[function_realm_key] = string_value(realm)
	}
	return value_with_own_properties(base, base.fields, hidden)
}

fn other_realm_function_constructor() Value {
	return function_with_metadata(native_function_value('OtherRealm.Function', 0), 'Function', 1)
}

fn other_realm_array_constructor() Value {
	return value_with_realm(builtin_array_object(), other_realm_name)
}

fn other_realm_object_constructor() Value {
	return value_with_realm(builtin_object_object(), other_realm_name)
}

fn other_realm_string_constructor() Value {
	return value_with_realm(builtin_string_object(), other_realm_name)
}

fn is_array_constructor_intrinsic(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Array'
}

fn (mut runtime Runtime) other_realm_function_value(args []Value) !Value {
	return value_with_realm(runtime.function_constructor_value(args)!, other_realm_name)
}

fn other_realm_array_buffer_constructor() Value {
	return function_with_metadata(native_function_value('OtherRealm.ArrayBuffer', 0),
		'ArrayBuffer', 1).with_hidden_static_methods({
		'prototype': other_realm_array_buffer_prototype_object()
	})
}

fn other_realm_array_buffer_prototype_object() Value {
	return object_value_with_hidden({}, builtin_array_buffer_prototype_object().hidden,
		'ArrayBuffer.prototype')
}

fn other_realm_aggregate_error_constructor() Value {
	mut ctor := builtin_aggregate_error_constructor()
	ctor = value_with_realm(ctor, other_realm_name)
	mut hidden := ctor.hidden.clone()
	hidden['prototype'] = other_realm_aggregate_error_prototype_object()
	return ctor.with_hidden_static_methods(hidden)
}

fn other_realm_aggregate_error_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, aggregate_error_prototype_object().hidden,
		error_prototype_value('Error'), 'AggregateError', 'other.AggregateError.prototype')
}

fn other_realm_suppressed_error_constructor() Value {
	mut ctor := builtin_suppressed_error_constructor()
	ctor = value_with_realm(ctor, other_realm_name)
	mut hidden := ctor.hidden.clone()
	hidden['prototype'] = other_realm_suppressed_error_prototype_object()
	return ctor.with_hidden_static_methods(hidden)
}

fn other_realm_suppressed_error_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, suppressed_error_prototype_object().hidden,
		error_prototype_value('Error'), 'SuppressedError', 'other.SuppressedError.prototype')
}
