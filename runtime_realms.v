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
	return other_realm_function_constructor_with_global(undefined_value())
}

fn other_realm_function_constructor_with_global(global Value) Value {
	mut constructor := other_realm_function_constructor_reference_with_global(global)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_function_prototype_object_with_global(global)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return value_with_realm(constructor.with_hidden_static_methods(hidden), other_realm_name)
}

fn other_realm_function_constructor_reference_with_global(global Value) Value {
	mut constructor := function_with_metadata(native_function_value('OtherRealm.Function', 0),
		'Function', 1)
	if global.kind == .undefined {
		return value_with_realm(constructor, other_realm_name)
	}
	mut hidden := constructor.hidden.clone()
	hidden[realm_global_binding_key] = global
	return value_with_realm(constructor.with_hidden_static_methods(hidden), other_realm_name)
}

fn other_realm_function_prototype_object_with_global(global Value) Value {
	mut hidden := builtin_function_prototype_object().hidden.clone()
	hidden['constructor'] = other_realm_function_constructor_reference_with_global(global)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'Function', 'other.Function.prototype')
}

fn other_realm_array_constructor() Value {
	return value_with_realm(builtin_array_object(), other_realm_name)
}

fn other_realm_object_constructor() Value {
	mut constructor := value_with_realm(builtin_object_object(), other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_object_prototype_object()
	return value_with_own_properties(constructor, constructor.fields, hidden)
}

fn other_realm_proxy_constructor() Value {
	return value_with_realm(builtin_proxy_constructor(), other_realm_name)
}

fn other_realm_object_prototype_object() Value {
	mut hidden := builtin_object_prototype_object().hidden.clone()
	hidden['constructor'] = value_with_realm(global_native_function('Object'), other_realm_name)
	return builtin_object_with_identity({}, hidden, 'Object', 'other.Object.prototype')
}

fn other_realm_string_constructor() Value {
	mut constructor := value_with_realm(builtin_string_object(), other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_string_prototype_object()
	return constructor.with_hidden_static_methods(hidden)
}

fn other_realm_number_constructor() Value {
	mut constructor := value_with_realm(builtin_number_object(), other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_number_prototype_object()
	return constructor.with_hidden_static_methods(hidden)
}

fn other_realm_bigint_constructor() Value {
	mut constructor := value_with_realm(builtin_bigint_object(), other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_bigint_prototype_object()
	return constructor.with_hidden_static_methods(hidden)
}

fn other_realm_boolean_constructor() Value {
	mut constructor := value_with_realm(builtin_boolean_object(), other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_boolean_prototype_object()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return constructor.with_hidden_static_methods(hidden)
}

fn other_realm_date_constructor() Value {
	mut constructor := value_with_realm(builtin_date_constructor(), other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_date_prototype_object()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return constructor.with_hidden_static_methods(hidden)
}

fn other_realm_boolean_prototype_object() Value {
	mut hidden := builtin_boolean_prototype_object().hidden.clone()
	hidden['constructor'] = value_with_realm(builtin_boolean_object(), other_realm_name)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'Boolean', 'other.Boolean.prototype')
}

fn other_realm_number_prototype_object() Value {
	mut hidden := builtin_number_prototype_object().hidden.clone()
	hidden['constructor'] = value_with_realm(builtin_number_object(), other_realm_name)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'Number', 'other.Number.prototype')
}

fn other_realm_string_prototype_object() Value {
	mut hidden := builtin_string_prototype_object().hidden.clone()
	hidden['constructor'] = value_with_realm(builtin_string_object(), other_realm_name)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'String', 'other.String.prototype')
}

fn other_realm_bigint_prototype_object() Value {
	mut hidden := builtin_bigint_prototype_object().hidden.clone()
	hidden['constructor'] = value_with_realm(builtin_bigint_object(), other_realm_name)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'BigInt', 'other.BigInt.prototype')
}

fn other_realm_date_prototype_object() Value {
	mut hidden := builtin_date_prototype_object().hidden.clone()
	hidden['constructor'] = value_with_realm(builtin_date_constructor(), other_realm_name)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'Date', 'other.Date.prototype')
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

fn (mut runtime Runtime) test262_create_realm_object() Value {
	mut global := runtime.object_value_with_identity(object_value(test262_create_realm_globals()))
	mut fields := global.fields.clone()
	fields['Function'] = other_realm_function_constructor_with_global(global)
	global = runtime.object_value_preserve_identity(global, value_with_own_properties(global,
		fields, global.hidden))
	return object_value({
		'global': global
	})
}

fn test262_create_realm_globals() map[string]Value {
	mut globals := {
		'AggregateError':       other_realm_aggregate_error_constructor()
		'Array':                other_realm_array_constructor()
		'ArrayBuffer':          other_realm_array_buffer_constructor()
		'AsyncDisposableStack': other_realm_disposable_stack_constructor('AsyncDisposableStack')
		'BigInt':               other_realm_bigint_constructor()
		'Boolean':              other_realm_boolean_constructor()
		'DataView':             other_realm_data_view_constructor()
		'Date':                 other_realm_date_constructor()
		'DisposableStack':      other_realm_disposable_stack_constructor('DisposableStack')
		'eval':                 native_function_value('OtherRealm.eval', 0)
		'Error':                other_realm_error_constructor('Error')
		'EvalError':            other_realm_error_constructor('EvalError')
		'Function':             other_realm_function_constructor()
		'FinalizationRegistry': other_realm_weak_ref_constructor('FinalizationRegistry')
		'Iterator':             other_realm_iterator_constructor()
		'Map':                  other_realm_collection_constructor('Map')
		'Number':               other_realm_number_constructor()
		'Object':               other_realm_object_constructor()
		'Proxy':                other_realm_proxy_constructor()
		'RegExp':               other_realm_regexp_constructor()
		'Set':                  other_realm_collection_constructor('Set')
		'String':               other_realm_string_constructor()
		'SuppressedError':      other_realm_suppressed_error_constructor()
		'SharedArrayBuffer':    other_realm_shared_array_buffer_constructor()
		'RangeError':           other_realm_error_constructor('RangeError')
		'ReferenceError':       other_realm_error_constructor('ReferenceError')
		'SyntaxError':          other_realm_error_constructor('SyntaxError')
		'TypeError':            other_realm_error_constructor('TypeError')
		'URIError':             other_realm_error_constructor('URIError')
		'WeakMap':              other_realm_collection_constructor('WeakMap')
		'WeakRef':              other_realm_weak_ref_constructor('WeakRef')
		'WeakSet':              other_realm_collection_constructor('WeakSet')
	}
	for name in typed_array_constructor_names {
		globals[name] = other_realm_typed_array_constructor(name)
	}
	return globals
}

fn other_realm_async_function_constructor() Value {
	return other_realm_async_function_constructor_with_global(undefined_value())
}

fn other_realm_async_function_constructor_with_global(global Value) Value {
	mut constructor := async_function_constructor_reference_with_native(other_realm_async_function_constructor_native,
		other_realm_async_function_prototype_reference(), other_realm_name)
	mut hidden := constructor.hidden.clone()
	if global.kind != .undefined {
		hidden[realm_global_binding_key] = global
	}
	return value_with_realm(value_with_own_properties(constructor, constructor.fields, hidden),
		other_realm_name)
}

fn other_realm_async_function_prototype_object() Value {
	return other_realm_async_function_prototype_object_with_global(undefined_value())
}

fn other_realm_async_function_prototype_object_with_global(global Value) Value {
	return builtin_object_with_prototype_identity({},
		async_function_prototype_hidden(other_realm_async_function_constructor_with_global(global)),
		builtin_function_prototype_object(), 'AsyncFunction.prototype',
		'other.AsyncFunction.prototype')
}

fn other_realm_async_function_prototype_reference() Value {
	return builtin_object_with_prototype_identity({}, async_function_prototype_hidden(native_function_value(other_realm_async_function_constructor_native,
		0)), builtin_function_prototype_object(), 'AsyncFunction.prototype',
		'other.AsyncFunction.prototype')
}

fn other_realm_async_function_prototype_surface_with_global(global Value) Value {
	return builtin_object_with_prototype_identity({},
		async_function_prototype_hidden(other_realm_async_function_constructor_with_global(global)),
		builtin_function_prototype_object(), 'AsyncFunction.prototype',
		'other.AsyncFunction.prototype')
}

fn other_realm_async_generator_function_constructor() Value {
	return other_realm_async_generator_function_constructor_with_global(undefined_value())
}

fn other_realm_async_generator_function_constructor_with_global(global Value) Value {
	mut hidden := function_with_metadata(native_function_value(other_realm_async_generator_function_constructor_native, 0),
		'AsyncGeneratorFunction', 1).hidden.clone()
	hidden['prototype'] = other_realm_async_generator_function_prototype_reference()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	if global.kind != .undefined {
		hidden[realm_global_binding_key] = global
	}
	return value_with_realm(native_function_value(other_realm_async_generator_function_constructor_native,
		0).with_hidden_static_methods(hidden), other_realm_name)
}

fn other_realm_async_generator_function_prototype_object() Value {
	return other_realm_async_generator_function_prototype_object_with_global(undefined_value())
}

fn other_realm_async_generator_function_prototype_object_with_global(global Value) Value {
	return builtin_object_with_prototype_identity({},
		async_generator_function_prototype_hidden(other_realm_async_generator_function_constructor_reference_with_global(global)),
		builtin_function_prototype_object(), 'AsyncGeneratorFunction.prototype',
		'other.AsyncGeneratorFunction.prototype')
}

fn other_realm_async_generator_function_constructor_reference_with_global(global Value) Value {
	mut hidden := function_with_metadata(native_function_value(other_realm_async_generator_function_constructor_native, 0),
		'AsyncGeneratorFunction', 1).hidden.clone()
	hidden['prototype'] = other_realm_async_generator_function_prototype_reference()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	if global.kind != .undefined {
		hidden[realm_global_binding_key] = global
	}
	return value_with_realm(native_function_value(other_realm_async_generator_function_constructor_native,
		0).with_hidden_static_methods(hidden), other_realm_name)
}

fn other_realm_async_generator_function_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'AsyncGeneratorFunction.prototype',
		'other.AsyncGeneratorFunction.prototype')
}

fn other_realm_async_generator_prototype_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': builtin_object_with_identity({}, {}, 'AsyncGeneratorFunction.prototype',
			'other.AsyncGeneratorFunction.prototype')
		'next':        async_generator_prototype_method(async_generator_next_native, 'next', 1)
		'return':      async_generator_prototype_method(async_generator_return_native, 'return', 1)
		'throw':       async_generator_prototype_method(async_generator_throw_native, 'throw', 1)
		tag_key:       string_value('AsyncGenerator')
	}
	hidden[descriptor_writable_key('constructor')] = bool_value(false)
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_prototype_identity({}, hidden,
		other_realm_async_iterator_prototype_object(), 'AsyncGenerator',
		'other.AsyncGenerator.prototype')
}

fn (mut runtime Runtime) other_realm_async_generator_function_constructor_value(func Value, args []Value) !Value {
	global := func.hidden[realm_global_binding_key] or { undefined_value() }
	closure := if global.kind == .undefined {
		map[string]Value{}
	} else {
		runtime.realm_global_closure(global)
	}
	return runtime.async_generator_function_constructor_value_with_realm(args, other_realm_name,
		closure)
}

fn (mut runtime Runtime) other_realm_async_function_constructor_value(func Value, args []Value) !Value {
	global := func.hidden[realm_global_binding_key] or { undefined_value() }
	closure := if global.kind == .undefined {
		map[string]Value{}
	} else {
		runtime.realm_global_closure(global)
	}
	return runtime.async_function_constructor_value_with_realm(args, other_realm_name, closure)
}

fn (mut runtime Runtime) other_realm_eval_source_text(source string, global Value) !Value {
	result := runtime.eval_source_text(source)!
	if is_generator_function(result) {
		return runtime.other_realm_generator_function_value(result, global)
	}
	if is_async_function(result) {
		return runtime.other_realm_async_function_value(result, global)
	}
	if is_async_generator_function(result) {
		return runtime.other_realm_async_generator_function_value(result, global)
	}
	return value_with_realm(result, other_realm_name)
}

fn (mut runtime Runtime) other_realm_async_function_value(func Value, global Value) Value {
	closure := runtime.realm_global_closure(global)
	mut result := function_value_with_async_prototype_for_realm(Value{
		...func
		closure: closure
	}, other_realm_name)
	result = value_with_realm(result, other_realm_name)
	prototype := other_realm_async_function_prototype_surface_with_global(global)
	mut hidden := result.hidden.clone()
	hidden[object_prototype_storage_key] = prototype
	result = value_with_own_properties(result, result.fields, hidden)
	return runtime.function_value_with_identity(Value{
		...result
		has_proto:    true
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
	})
}

fn (mut runtime Runtime) other_realm_async_generator_function_value(func Value, global Value) Value {
	closure := runtime.realm_global_closure(global)
	mut result := function_value_with_async_generator_prototype_for_realm(Value{
		...func
		closure: closure
	}, other_realm_name)
	result = function_value_with_internal_prototype(result,
		other_realm_async_generator_function_prototype_object_with_global(global))
	result = value_with_realm(result, other_realm_name)
	mut prototype := object_property_lookup(result, 'prototype')
	mut prototype_hidden := prototype.hidden.clone()
	prototype_hidden['constructor'] =
		other_realm_async_generator_function_constructor_with_global(global)
	prototype = value_with_own_properties(prototype, prototype.fields, prototype_hidden)
	mut hidden := result.hidden.clone()
	hidden['prototype'] = prototype
	return runtime.function_value_with_identity(value_with_own_properties(result, result.fields,
		hidden))
}

fn (mut runtime Runtime) realm_global_closure(global Value) map[string]Value {
	live := runtime.live_identity_value(global)
	mut closure := map[string]Value{}
	for key, value in live.fields {
		closure[key] = value
	}
	for key, value in live.hidden {
		if !is_internal_storage_key(key) {
			closure[key] = value
		}
	}
	closure[realm_global_binding_key] = live
	return closure
}

fn (mut runtime Runtime) sync_realm_global_closure(closure map[string]Value) {
	global := closure[realm_global_binding_key] or { return }
	if global.kind != .object {
		return
	}
	live := runtime.live_identity_value(global)
	mut fields := live.fields.clone()
	mut hidden := live.hidden.clone()
	for key, value in closure {
		if key in [realm_global_binding_key, 'this', 'arguments', new_target_binding_name] {
			continue
		}
		if key in hidden {
			hidden[key] = value
		} else if key in fields {
			fields[key] = value
		}
	}
	runtime.object_value_preserve_identity(live, value_with_own_properties(live, fields, hidden))
}

fn is_array_constructor_intrinsic(value Value) bool {
	return value.kind == .native_func && value.text == 'Global.Array'
}

fn (mut runtime Runtime) other_realm_function_value(func Value, args []Value) !Value {
	texts := runtime.dynamic_function_texts(args)!
	if runtime.throwing {
		return undefined_value()
	}
	global := func.hidden[realm_global_binding_key] or { undefined_value() }
	closure := if global.kind == .undefined {
		map[string]Value{}
	} else {
		runtime.realm_global_closure(global)
	}
	result := function_constructor_from_texts_with_closure_for_realm(texts, closure,
		other_realm_name) or { return runtime.throw_syntax_error(err.msg()) }
	return runtime.function_value_with_identity(value_with_realm(result, other_realm_name))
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
		other_realm_object_prototype_object(), 'Iterator', 'other.Iterator.prototype')
}

fn other_realm_async_iterator_prototype_object() Value {
	return builtin_object_with_prototype_identity({},
		builtin_async_iterator_prototype_object().hidden, other_realm_object_prototype_object(),
		'AsyncIterator', 'other.AsyncIterator.prototype')
}

fn other_realm_aggregate_error_constructor() Value {
	return other_realm_error_constructor('AggregateError')
}

fn other_realm_aggregate_error_prototype_object() Value {
	return other_realm_error_prototype_object('AggregateError')
}

fn other_realm_suppressed_error_constructor() Value {
	return other_realm_error_constructor('SuppressedError')
}

fn other_realm_suppressed_error_prototype_object() Value {
	return other_realm_error_prototype_object('SuppressedError')
}

fn other_realm_error_constructor(name string) Value {
	mut ctor := value_with_realm(error_constructor_function(name), other_realm_name)
	mut hidden := ctor.hidden.clone()
	hidden['prototype'] = other_realm_error_prototype_object(name)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return ctor.with_hidden_static_methods(hidden)
}

fn other_realm_error_prototype_object(name string) Value {
	prototype := if name == 'Error' {
		builtin_object_prototype_object()
	} else {
		other_realm_error_prototype_object('Error')
	}
	mut hidden := error_prototype_hidden(name, other_realm_name)
	hidden['constructor'] = value_with_realm(error_constructor_function(name), other_realm_name)
	return builtin_object_with_prototype_identity({}, hidden, prototype, name,
		'other.${name}.prototype')
}
