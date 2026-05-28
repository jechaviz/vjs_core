module veloscript_core

const iterator_dispose_native = '__veloscript_iterator_dispose__'
const iterator_constructor_getter_native = '__veloscript_iterator_constructor_get__'
const iterator_constructor_setter_native = '__veloscript_iterator_constructor_set__'
const iterator_to_string_tag_getter_native = '__veloscript_iterator_to_string_tag_get__'
const iterator_to_string_tag_setter_native = '__veloscript_iterator_to_string_tag_set__'

fn iterator_prototype_surface_hidden(mut hidden map[string]Value) {
	hidden.delete('constructor')
	hidden[accessor_get_key('constructor')] = iterator_prototype_method(iterator_constructor_getter_native,
		0, 'get constructor', 0)
	hidden[accessor_set_key('constructor')] = iterator_prototype_method(iterator_constructor_setter_native,
		0, 'set constructor', 1)
	tag_key := property_key(symbol_to_string_tag_value())
	hidden.delete(tag_key)
	hidden.delete(descriptor_writable_key(tag_key))
	hidden[accessor_get_key(tag_key)] = iterator_prototype_method(iterator_to_string_tag_getter_native,
		0, 'get [Symbol.toStringTag]', 0)
	hidden[accessor_set_key(tag_key)] = iterator_prototype_method(iterator_to_string_tag_setter_native,
		0, 'set [Symbol.toStringTag]', 1)
	hidden[property_key(symbol_dispose_value())] = iterator_prototype_method(iterator_dispose_native,
		0, '[Symbol.dispose]', 0)
}

fn (mut runtime Runtime) call_iterator_dispose_with_receiver(receiver Value) !Value {
	return_method := runtime.object_get_property_value(receiver, 'return')!
	if runtime.throwing {
		return undefined_value()
	}
	if return_method.is_nullish() {
		return undefined_value()
	}
	if !is_callable(return_method) {
		return runtime.throw_type_error('Iterator.prototype[Symbol.dispose] return is not callable')
	}
	runtime.call_callable_value_preserving_this_update(return_method, [], receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	return undefined_value()
}

fn (mut runtime Runtime) call_iterator_constructor_getter() !Value {
	return runtime.lookup('Iterator') or { global_native_function('Iterator') }
}

fn (mut runtime Runtime) call_iterator_constructor_setter(receiver Value, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return runtime.iterator_prototype_setter_ignoring_home(receiver, 'constructor', value)
}

fn call_iterator_to_string_tag_getter() Value {
	return string_value('Iterator')
}

fn (mut runtime Runtime) call_iterator_to_string_tag_setter(receiver Value, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return runtime.iterator_prototype_setter_ignoring_home(receiver,
		property_key(symbol_to_string_tag_value()), value)
}

fn (mut runtime Runtime) iterator_prototype_setter_ignoring_home(receiver Value, key string, value Value) !Value {
	if !iterator_concat_is_object(receiver) {
		return runtime.throw_type_error('Iterator.prototype setter receiver is not an object')
	}
	if same_object_identity(receiver, builtin_iterator_prototype_object()) {
		return runtime.throw_type_error('Iterator.prototype setter receiver is Iterator.prototype')
	}
	mut fields := receiver.fields.clone()
	mut hidden := receiver.hidden.clone()
	if key in hidden {
		hidden[key] = value
	} else {
		fields[key] = value
	}
	updated := value_with_own_properties(receiver, fields, hidden)
	runtime.sync_identity_aliases(receiver, updated)
	return undefined_value()
}
