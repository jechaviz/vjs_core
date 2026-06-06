module veloscript_core

fn other_realm_generator_function_constructor() Value {
	return other_realm_generator_function_constructor_with_global(undefined_value())
}

fn other_realm_generator_function_constructor_with_global(global Value) Value {
	mut hidden := function_with_metadata(native_function_value(other_realm_generator_function_constructor_native, 0),
		'GeneratorFunction', 1).hidden.clone()
	hidden['prototype'] = other_realm_generator_function_prototype_reference()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	if global.kind != .undefined {
		hidden[realm_global_binding_key] = global
	}
	return value_with_realm(native_function_value(other_realm_generator_function_constructor_native,
		0).with_hidden_static_methods(hidden), other_realm_name)
}

fn other_realm_generator_function_prototype_object() Value {
	return other_realm_generator_function_prototype_object_with_global(undefined_value())
}

fn other_realm_generator_function_prototype_object_with_global(global Value) Value {
	return builtin_object_with_prototype_identity({},
		generator_function_prototype_hidden(other_realm_generator_function_constructor_reference_with_global(global)),
		builtin_function_prototype_object(), 'GeneratorFunction.prototype',
		'other.GeneratorFunction.prototype')
}

fn other_realm_generator_function_constructor_reference_with_global(global Value) Value {
	mut hidden := function_with_metadata(native_function_value(other_realm_generator_function_constructor_native, 0),
		'GeneratorFunction', 1).hidden.clone()
	hidden['prototype'] = other_realm_generator_function_prototype_reference()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	if global.kind != .undefined {
		hidden[realm_global_binding_key] = global
	}
	return value_with_realm(native_function_value(other_realm_generator_function_constructor_native,
		0).with_hidden_static_methods(hidden), other_realm_name)
}

fn other_realm_generator_function_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'GeneratorFunction.prototype',
		'other.GeneratorFunction.prototype')
}

fn other_realm_generator_prototype_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor':                         builtin_object_with_identity({}, {},
			'GeneratorFunction.prototype', 'other.GeneratorFunction.prototype')
		'next':                                generator_prototype_method(generator_next_native,
			'next', 1)
		'return':                              generator_prototype_method(generator_return_native,
			'return', 1)
		'throw':                               generator_prototype_method(generator_throw_native,
			'throw', 1)
		property_key(symbol_iterator_value()): generator_prototype_method(generator_iterator_native,
			'[Symbol.iterator]', 0)
		tag_key:                               string_value('Generator')
	}
	hidden[descriptor_writable_key('constructor')] = bool_value(false)
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_prototype_identity({}, hidden,
		other_realm_iterator_prototype_object(), 'Generator', 'other.Generator.prototype')
}

fn (mut runtime Runtime) other_realm_generator_function_constructor_value(func Value, args []Value) !Value {
	global := func.hidden[realm_global_binding_key] or { undefined_value() }
	closure := if global.kind == .undefined {
		map[string]Value{}
	} else {
		runtime.realm_global_closure(global)
	}
	return runtime.generator_function_constructor_value_with_realm(args, other_realm_name, closure)
}

fn (mut runtime Runtime) other_realm_generator_function_value(func Value, global Value) Value {
	closure := runtime.realm_global_closure(global)
	mut result := function_value_with_generator_prototype_for_realm(Value{
		...func
		closure: closure
	}, other_realm_name)
	result = function_value_with_internal_prototype(result,
		other_realm_generator_function_prototype_object_with_global(global))
	result = value_with_realm(result, other_realm_name)
	mut prototype := object_property_lookup(result, 'prototype')
	mut prototype_hidden := prototype.hidden.clone()
	prototype_hidden['constructor'] = other_realm_generator_function_constructor_with_global(global)
	prototype = value_with_own_properties(prototype, prototype.fields, prototype_hidden)
	mut hidden := result.hidden.clone()
	hidden['prototype'] = prototype
	return runtime.function_value_with_identity(value_with_own_properties(result, result.fields,
		hidden))
}
