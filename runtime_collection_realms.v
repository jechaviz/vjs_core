module veloscript_core

fn other_realm_collection_constructor(name string) Value {
	mut constructor := value_with_realm(function_with_metadata(native_function_value('OtherRealm.${name}', 0),
		name, 0), other_realm_name)
	mut hidden := constructor.hidden.clone()
	hidden['prototype'] = other_realm_collection_prototype_object(name)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return constructor.with_hidden_static_methods(hidden)
}

fn other_realm_collection_constructor_reference(name string) Value {
	return value_with_realm(function_with_metadata(native_function_value('OtherRealm.${name}', 0),
		name, 0), other_realm_name)
}

fn other_realm_collection_prototype_object(name string) Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': other_realm_collection_constructor_reference(name)
		tag_key:       string_value(name)
	}
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_prototype_identity({}, hidden,
		other_realm_object_prototype_object(), '${name}.prototype', 'other.${name}.prototype')
}
