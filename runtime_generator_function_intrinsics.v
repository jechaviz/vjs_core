module veloscript_core

const generator_function_constructor_native = 'Global.GeneratorFunction'
const other_realm_generator_function_constructor_native = 'OtherRealm.GeneratorFunction'

fn builtin_generator_prototype_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor':                         generator_function_prototype_identity_reference()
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
	return builtin_object_with_prototype_identity({}, hidden, builtin_iterator_prototype_object(),
		'Generator', 'Generator.prototype')
}

fn builtin_generator_function_prototype_object() Value {
	return builtin_object_with_prototype_identity({},
		generator_function_prototype_hidden(generator_function_constructor_reference()),
		builtin_function_prototype_object(), 'GeneratorFunction.prototype',
		'GeneratorFunction.prototype')
}

fn generator_function_prototype_hidden(constructor Value) map[string]Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': constructor
		'prototype':   builtin_generator_prototype_object()
		tag_key:       string_value('GeneratorFunction')
	}
	hidden[descriptor_writable_key('constructor')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn generator_function_constructor_reference() Value {
	mut hidden := function_with_metadata(native_function_value(generator_function_constructor_native, 0),
		'GeneratorFunction', 1).hidden.clone()
	hidden['prototype'] = generator_function_prototype_reference()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return native_function_value(generator_function_constructor_native, 0).with_hidden_static_methods(hidden)
}

fn generator_function_prototype_reference() Value {
	return builtin_object_with_identity({}, generator_function_prototype_hidden(native_function_value(generator_function_constructor_native,
		0)), 'GeneratorFunction.prototype', 'GeneratorFunction.prototype')
}

fn generator_function_prototype_identity_reference() Value {
	return builtin_object_with_identity({}, {}, 'GeneratorFunction.prototype',
		'GeneratorFunction.prototype')
}

fn generator_function_instance_prototype_for_realm(realm string) Value {
	if realm == other_realm_name {
		return object_value_with_prototype({}, {}, other_realm_generator_prototype_object(),
			'Generator')
	}
	return object_value_with_prototype({}, {}, builtin_generator_prototype_object(), 'Generator')
}

fn generator_function_intrinsic_prototype_for_realm(realm string) Value {
	if realm == other_realm_name {
		return other_realm_generator_function_prototype_object()
	}
	return builtin_generator_function_prototype_object()
}

fn function_value_with_generator_prototype(value Value) Value {
	return function_value_with_generator_prototype_for_realm(value, default_realm_name)
}

fn function_value_with_generator_prototype_for_realm(value Value, realm string) Value {
	mut hidden := value.hidden.clone()
	hidden['prototype'] = generator_function_instance_prototype_for_realm(realm)
	return function_value_with_internal_prototype(value_with_own_properties(value, value.fields,
		hidden), generator_function_intrinsic_prototype_for_realm(realm))
}

fn generator_prototype_method(native_name string, name string, length int) Value {
	return function_with_metadata(native_function_value(native_name, -1), name, length)
}

fn generator_function_instanceof(left Value, right Value) bool {
	return left.kind == .func && is_generator_function(left) && right.kind == .native_func
		&& right.text in [generator_function_constructor_native, other_realm_generator_function_constructor_native]
}
