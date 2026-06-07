module veloscript_core

const async_function_constructor_native = 'Global.AsyncFunction'
const other_realm_async_function_constructor_native = 'OtherRealm.AsyncFunction'

fn function_value_with_async_prototype(value Value) Value {
	return function_value_with_async_prototype_for_realm(value, default_realm_name)
}

fn function_value_with_async_prototype_for_realm(value Value, realm string) Value {
	mut hidden := value.hidden.clone()
	hidden.delete('prototype')
	prototype := async_function_prototype_surface_for_realm(realm)
	if is_object_like_prototype(prototype) {
		hidden[object_prototype_storage_key] = prototype
	}
	return Value{
		...value_with_own_properties(value, value.fields, hidden)
		has_proto:    is_object_like_prototype(prototype)
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
	}
}

fn builtin_async_function_prototype_object() Value {
	return builtin_object_with_prototype_identity({},
		async_function_prototype_hidden(async_function_constructor_reference()),
		builtin_function_prototype_object(), 'AsyncFunction.prototype', 'AsyncFunction.prototype')
}

fn async_function_prototype_hidden(constructor Value) map[string]Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': constructor
		tag_key:       string_value('AsyncFunction')
	}
	hidden[descriptor_writable_key('constructor')] = bool_value(false)
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn async_function_constructor_reference() Value {
	return async_function_constructor_reference_with_native(async_function_constructor_native,
		async_function_prototype_reference(), default_realm_name)
}

fn async_function_constructor_reference_with_native(native_name string, prototype Value, realm string) Value {
	constructor_prototype := if realm == other_realm_name {
		other_realm_function_constructor()
	} else {
		global_native_function('Function')
	}
	mut constructor := function_value_with_internal_prototype(function_with_metadata(native_function_value(native_name, 0),
		'AsyncFunction', 1), constructor_prototype)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	constructor = value_with_own_properties(constructor, constructor.fields, hidden)
	return value_with_realm(constructor, realm)
}

fn async_function_prototype_reference() Value {
	return builtin_object_with_prototype_identity({}, async_function_prototype_hidden(native_function_value(async_function_constructor_native,
		0)), builtin_function_prototype_object(), 'AsyncFunction.prototype',
		'AsyncFunction.prototype')
}

fn async_function_prototype_surface_for_realm(realm string) Value {
	if realm == other_realm_name {
		return builtin_object_with_prototype_identity({},
			async_function_prototype_hidden(other_realm_async_function_constructor()),
			builtin_function_prototype_object(), 'AsyncFunction.prototype',
			'other.AsyncFunction.prototype')
	}
	return builtin_object_with_prototype_identity({},
		async_function_prototype_hidden(async_function_constructor_reference()),
		builtin_function_prototype_object(), 'AsyncFunction.prototype', 'AsyncFunction.prototype')
}

fn async_function_intrinsic_prototype_for_realm(realm string) Value {
	if realm == other_realm_name {
		return other_realm_async_function_prototype_object()
	}
	return builtin_async_function_prototype_object()
}

fn async_function_instanceof(left Value, right Value) bool {
	return left.kind == .func && is_async_function(left) && right.kind == .native_func
		&& right.text in [async_function_constructor_native, other_realm_async_function_constructor_native]
}
