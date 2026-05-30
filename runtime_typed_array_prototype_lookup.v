module veloscript_core

fn typed_array_instance_prototype_property_value(name string, key string) Value {
	if key == 'BYTES_PER_ELEMENT' {
		return number_value(typed_array_bytes(name))
	}
	if key == 'constructor' {
		return builtin_typed_array_constructor_reference(name)
	}
	if key == accessor_get_key('buffer') {
		return typed_array_prototype_getter('buffer')
	}
	if key == accessor_get_key('byteLength') {
		return typed_array_prototype_getter('byteLength')
	}
	if key == accessor_get_key('byteOffset') {
		return typed_array_prototype_getter('byteOffset')
	}
	if key == accessor_get_key(property_key(symbol_to_string_tag_value())) {
		return typed_array_to_string_tag_getter()
	}
	if key == property_key(symbol_iterator_value()) {
		return typed_array_prototype_method('values', 0)
	}
	return typed_array_prototype_member_value(key)
}

fn typed_array_instance_has_prototype_property(_name string, key string) bool {
	if key in ['BYTES_PER_ELEMENT', 'constructor', 'buffer', 'byteLength', 'byteOffset',
		property_key(symbol_to_string_tag_value()), property_key(symbol_iterator_value())] {
		return true
	}
	if _ := typed_array_prototype_method_length(key) {
		return true
	}
	return false
}
