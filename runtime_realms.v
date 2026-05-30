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

fn other_realm_typed_array_constructor(name string) Value {
	mut constructor := builtin_typed_array_constructor(name)
	constructor = value_with_realm(constructor, other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_typed_array_prototype_object(name)
	return constructor.with_hidden_static_methods(hidden)
}

fn other_realm_typed_array_prototype_object(name string) Value {
	mut hidden := builtin_typed_array_prototype_object(name).hidden.clone()
	hidden['constructor'] = function_with_metadata(native_function_value('OtherRealm.${name}', 0),
		name, 3)
	return builtin_object_with_prototype_identity({}, hidden,
		builtin_typed_array_intrinsic_prototype_reference(), '${name}.prototype',
		'other.${name}.prototype')
}

fn test262_create_realm_object() Value {
	return object_value({
		'global': object_value(test262_create_realm_globals())
	})
}

fn test262_create_realm_globals() map[string]Value {
	mut globals := {
		'AggregateError':       other_realm_aggregate_error_constructor()
		'Array':                other_realm_array_constructor()
		'ArrayBuffer':          other_realm_array_buffer_constructor()
		'AsyncDisposableStack': other_realm_disposable_stack_constructor('AsyncDisposableStack')
		'DataView':             other_realm_data_view_constructor()
		'DisposableStack':      other_realm_disposable_stack_constructor('DisposableStack')
		'Function':             other_realm_function_constructor()
		'FinalizationRegistry': other_realm_weak_ref_constructor('FinalizationRegistry')
		'Iterator':             other_realm_iterator_constructor()
		'Object':               other_realm_object_constructor()
		'RegExp':               other_realm_regexp_constructor()
		'String':               other_realm_string_constructor()
		'SuppressedError':      other_realm_suppressed_error_constructor()
		'SharedArrayBuffer':    other_realm_shared_array_buffer_constructor()
		'TypeError':            global_native_function('TypeError')
		'WeakRef':              other_realm_weak_ref_constructor('WeakRef')
	}
	for name in typed_array_constructor_names {
		globals[name] = other_realm_typed_array_constructor(name)
	}
	return globals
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

fn other_realm_shared_array_buffer_constructor() Value {
	mut constructor := function_with_metadata(native_function_value('OtherRealm.SharedArrayBuffer', 0),
		'SharedArrayBuffer', 1)
	constructor = value_with_realm(constructor, other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_shared_array_buffer_prototype_object()
	return constructor.with_hidden_static_methods(hidden)
}

fn other_realm_shared_array_buffer_prototype_object() Value {
	mut hidden := builtin_shared_array_buffer_prototype_object().hidden.clone()
	hidden['constructor'] = native_function_value('OtherRealm.SharedArrayBuffer', 0)
	hidden[object_identity_key] = string_value('object:other.SharedArrayBuffer.prototype')
	return object_value_with_hidden({}, hidden, 'SharedArrayBuffer.prototype')
}

fn other_realm_data_view_constructor() Value {
	mut constructor := function_with_metadata(native_function_value('OtherRealm.DataView', 0),
		'DataView', 1)
	constructor = value_with_realm(constructor, other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_data_view_prototype_object()
	return constructor.with_hidden_static_methods(hidden)
}

fn other_realm_data_view_prototype_object() Value {
	mut hidden := builtin_data_view_prototype_object().hidden.clone()
	hidden['constructor'] = native_function_value('OtherRealm.DataView', 0)
	hidden[object_identity_key] = string_value('object:other.DataView.prototype')
	return object_value_with_hidden({}, hidden, 'DataView.prototype')
}

fn other_realm_weak_ref_constructor(name string) Value {
	mut ctor := weak_ref_constructor_value(name, other_realm_weak_ref_prototype_object(name))
	ctor = value_with_realm(ctor, other_realm_name)
	mut hidden := ctor.hidden.clone()
	hidden['prototype'] = other_realm_weak_ref_prototype_object(name)
	return ctor.with_hidden_static_methods(hidden)
}

fn other_realm_weak_ref_prototype_object(name string) Value {
	prototype := if name == 'WeakRef' {
		builtin_weak_ref_prototype_object()
	} else {
		builtin_finalization_registry_prototype_object()
	}
	return builtin_object_with_prototype_identity({}, prototype.hidden,
		builtin_object_prototype_object(), name, 'other.${name}.prototype')
}

fn other_realm_disposable_stack_constructor(name string) Value {
	mut ctor := builtin_disposable_stack_constructor(name)
	ctor = value_with_realm(ctor, other_realm_name)
	mut hidden := ctor.hidden.clone()
	hidden['prototype'] = other_realm_disposable_stack_prototype_object(name)
	return ctor.with_hidden_static_methods(hidden)
}

fn other_realm_disposable_stack_prototype_object(name string) Value {
	return builtin_object_with_prototype_identity({},
		builtin_disposable_stack_prototype_object(name).hidden, builtin_object_prototype_object(),
		name, 'other.${name}.prototype')
}

fn other_realm_iterator_constructor() Value {
	mut ctor := builtin_iterator_constructor()
	ctor = value_with_realm(ctor, other_realm_name)
	mut hidden := ctor.hidden.clone()
	hidden['prototype'] = other_realm_iterator_prototype_object()
	return ctor.with_hidden_static_methods(hidden)
}

fn other_realm_iterator_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, builtin_iterator_prototype_object().hidden,
		builtin_object_prototype_object(), 'Iterator', 'other.Iterator.prototype')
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
