module veloscript_core

const iterator_prototype_unbound_slot = -1
const async_iterator_identity_native = '__veloscript_async_iterator_identity__'
const async_iterator_async_dispose_native = '__veloscript_async_iterator_async_dispose__'

fn builtin_iterator_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, iterator_unbound_prototype_hidden(),
		builtin_object_prototype_object(), 'Iterator', 'Iterator.prototype')
}

fn builtin_iterator_prototype_reference() Value {
	return builtin_object_with_identity({}, {}, 'Iterator', 'Iterator.prototype')
}

fn iterator_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Iterator' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Iterator.prototype'
}

fn iterator_prototype_helper_method_names() []string {
	return ['drop', 'every', 'filter', 'find', 'flatMap', 'forEach', 'map', 'reduce', 'some', 'take',
		'toArray']
}

fn iterator_prototype_string_property_names() []string {
	mut names := iterator_prototype_helper_method_names()
	names << 'constructor'
	return names
}

fn iterator_prototype_reference_property_value(value Value, key string) Value {
	if !iterator_prototype_is_reference(value) {
		return undefined_value()
	}
	if is_iterator_prototype_helper_method_name(key) {
		return iterator_unbound_helper_method(key)
	}
	if key == property_key(symbol_iterator_value()) {
		return iterator_prototype_method(iterator_identity_native, iterator_prototype_unbound_slot,
			'[Symbol.iterator]', 0)
	}
	if key == property_key(symbol_dispose_value()) {
		return iterator_prototype_method(iterator_dispose_native, 0, '[Symbol.dispose]', 0)
	}
	if key == accessor_get_key('constructor') {
		return iterator_prototype_method(iterator_constructor_getter_native, 0, 'get constructor',
			0)
	}
	if key == accessor_set_key('constructor') {
		return iterator_prototype_method(iterator_constructor_setter_native, 0, 'set constructor',
			1)
	}
	tag_key := property_key(symbol_to_string_tag_value())
	if key == accessor_get_key(tag_key) {
		return iterator_prototype_method(iterator_to_string_tag_getter_native, 0,
			'get [Symbol.toStringTag]', 0)
	}
	if key == accessor_set_key(tag_key) {
		return iterator_prototype_method(iterator_to_string_tag_setter_native, 0,
			'set [Symbol.toStringTag]', 1)
	}
	return undefined_value()
}

fn iterator_prototype_reference_has_property(value Value, key string) bool {
	if key == 'constructor' || key == property_key(symbol_to_string_tag_value()) {
		return iterator_prototype_is_reference(value)
	}
	return iterator_prototype_reference_property_value(value, key).kind != .undefined
}

fn iterator_unbound_helper_method(name string) Value {
	return match name {
		'drop' {
			iterator_prototype_method(iterator_drop_native, iterator_prototype_unbound_slot,
				'drop', 1)
		}
		'every' {
			iterator_prototype_method(iterator_every_native, iterator_prototype_unbound_slot,
				'every', 1)
		}
		'filter' {
			iterator_prototype_method(iterator_filter_native, iterator_prototype_unbound_slot,
				'filter', 1)
		}
		'find' {
			iterator_prototype_method(iterator_find_native, iterator_prototype_unbound_slot,
				'find', 1)
		}
		'flatMap' {
			iterator_prototype_method(iterator_flat_map_native, iterator_prototype_unbound_slot,
				'flatMap', 1)
		}
		'forEach' {
			iterator_prototype_method(iterator_for_each_native, iterator_prototype_unbound_slot,
				'forEach', 1)
		}
		'map' {
			iterator_prototype_method(iterator_map_native, iterator_prototype_unbound_slot, 'map',
				1)
		}
		'reduce' {
			iterator_prototype_method(iterator_reduce_native, iterator_prototype_unbound_slot,
				'reduce', 1)
		}
		'some' {
			iterator_prototype_method(iterator_some_native, iterator_prototype_unbound_slot,
				'some', 1)
		}
		'take' {
			iterator_prototype_method(iterator_take_native, iterator_prototype_unbound_slot,
				'take', 1)
		}
		'toArray' {
			iterator_prototype_method(iterator_to_array_native, iterator_prototype_unbound_slot,
				'toArray', 0)
		}
		else {
			undefined_value()
		}
	}
}

fn is_iterator_prototype_helper_method_name(name string) bool {
	return match name {
		'drop', 'every', 'filter', 'find', 'flatMap', 'forEach', 'map', 'reduce', 'some', 'take',
		'toArray' {
			true
		}
		else {
			false
		}
	}
}

fn builtin_async_iterator_prototype_object() Value {
	mut hidden := {
		property_key(symbol_async_iterator_value()): async_iterator_prototype_method(async_iterator_identity_native,
			'[Symbol.asyncIterator]', 0)
		property_key(symbol_async_dispose_value()):  async_iterator_prototype_method(async_iterator_async_dispose_native,
			'[Symbol.asyncDispose]', 0)
	}
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'AsyncIterator', 'AsyncIterator.prototype')
}

fn builtin_async_generator_prototype_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': async_generator_function_prototype_identity_reference()
		'next':        async_generator_prototype_method(async_generator_next_native, 'next', 1)
		'return':      async_generator_prototype_method(async_generator_return_native, 'return', 1)
		'throw':       async_generator_prototype_method(async_generator_throw_native, 'throw', 1)
		tag_key:       string_value('AsyncGenerator')
	}
	hidden[descriptor_writable_key('constructor')] = bool_value(false)
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_prototype_identity({}, hidden,
		builtin_async_iterator_prototype_object(), 'AsyncGenerator', 'AsyncGenerator.prototype')
}

fn builtin_async_generator_function_prototype_object() Value {
	return builtin_object_with_prototype_identity({},
		async_generator_function_prototype_hidden(async_generator_function_constructor_reference()),
		builtin_function_prototype_object(), 'AsyncGeneratorFunction.prototype',
		'AsyncGeneratorFunction.prototype')
}

fn async_generator_function_prototype_hidden(constructor Value) map[string]Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': constructor
		'prototype':   builtin_async_generator_prototype_object()
		tag_key:       string_value('AsyncGeneratorFunction')
	}
	hidden[descriptor_writable_key('constructor')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn async_generator_function_constructor_reference() Value {
	mut hidden := function_with_metadata(native_function_value(async_generator_function_constructor_native, 0),
		'AsyncGeneratorFunction', 1).hidden.clone()
	hidden['prototype'] = async_generator_function_prototype_reference()
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return native_function_value(async_generator_function_constructor_native, 0).with_hidden_static_methods(hidden)
}

fn async_generator_function_prototype_reference() Value {
	return builtin_object_with_identity({}, async_generator_function_prototype_hidden(native_function_value(async_generator_function_constructor_native,
		0)), 'AsyncGeneratorFunction.prototype', 'AsyncGeneratorFunction.prototype')
}

fn async_generator_function_prototype_identity_reference() Value {
	return builtin_object_with_identity({}, {}, 'AsyncGeneratorFunction.prototype',
		'AsyncGeneratorFunction.prototype')
}

fn async_generator_function_prototype_object() Value {
	return object_value_with_prototype({}, {}, builtin_async_generator_prototype_object(),
		'AsyncGenerator')
}

fn async_generator_function_instance_prototype_for_realm(realm string) Value {
	if realm == other_realm_name {
		return object_value_with_prototype({}, {}, other_realm_async_generator_prototype_object(),
			'AsyncGenerator')
	}
	return async_generator_function_prototype_object()
}

fn async_generator_function_intrinsic_prototype_for_realm(realm string) Value {
	if realm == other_realm_name {
		return other_realm_async_generator_function_prototype_object()
	}
	return builtin_async_generator_function_prototype_object()
}

fn async_generator_prototype_method(native_name string, name string, length int) Value {
	return function_with_metadata(native_function_value(native_name, -1), name, length)
}

fn async_iterator_prototype_method(native_name string, name string, length int) Value {
	return function_with_metadata(native_function_value(native_name, 0), name, length)
}

fn iterator_unbound_prototype_hidden() map[string]Value {
	mut hidden := iterator_helper_methods_hidden(iterator_prototype_unbound_slot)
	hidden[property_key(symbol_iterator_value())] = iterator_prototype_method(iterator_identity_native,
		iterator_prototype_unbound_slot, '[Symbol.iterator]', 0)
	iterator_prototype_surface_hidden(mut hidden)
	return hidden
}

fn iterator_helper_methods_hidden(slot int) map[string]Value {
	return {
		'drop':    iterator_prototype_method(iterator_drop_native, slot, 'drop', 1)
		'every':   iterator_prototype_method(iterator_every_native, slot, 'every', 1)
		'filter':  iterator_prototype_method(iterator_filter_native, slot, 'filter', 1)
		'find':    iterator_prototype_method(iterator_find_native, slot, 'find', 1)
		'flatMap': iterator_prototype_method(iterator_flat_map_native, slot, 'flatMap', 1)
		'forEach': iterator_prototype_method(iterator_for_each_native, slot, 'forEach', 1)
		'map':     iterator_prototype_method(iterator_map_native, slot, 'map', 1)
		'reduce':  iterator_prototype_method(iterator_reduce_native, slot, 'reduce', 1)
		'some':    iterator_prototype_method(iterator_some_native, slot, 'some', 1)
		'take':    iterator_prototype_method(iterator_take_native, slot, 'take', 1)
		'toArray': iterator_prototype_method(iterator_to_array_native, slot, 'toArray', 0)
	}
}

fn iterator_receiver_is_object(value Value) bool {
	return is_constructor_return_object(value)
}

fn (mut runtime Runtime) call_iterator_to_array_with_receiver(receiver Value) !Value {
	if !iterator_receiver_is_object(receiver) {
		return runtime.throw_type_error('Iterator.prototype.toArray receiver is not an object')
	}
	return runtime.array_value(runtime.iterator_object_items(receiver)!)
}
