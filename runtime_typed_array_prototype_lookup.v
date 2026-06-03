module veloscript_core

fn typed_array_constructor_static_property_value(value Value, key string) Value {
	if value.kind != .native_func || !is_typed_array_native(value.text) {
		return undefined_value()
	}
	name := value.text.all_after('Global.')
	if key == 'BYTES_PER_ELEMENT' {
		return number_value(typed_array_bytes(name))
	}
	if key == 'prototype' {
		return builtin_typed_array_prototype_reference(name)
	}
	if key in ['from', 'of'] {
		return static_native_function(name, key)
	}
	if name == 'Uint8Array' && key in ['fromBase64', 'fromHex'] {
		return static_native_function(name, key)
	}
	return undefined_value()
}

fn typed_array_constructor_static_has_property(value Value, key string) bool {
	return typed_array_constructor_static_property_value(value, key).kind != .undefined
		|| typed_array_constructor_species_key(value, key)
}

fn typed_array_constructor_static_property_names(value Value) []string {
	if value.kind != .native_func || !is_typed_array_native(value.text) {
		return []
	}
	name := value.text.all_after('Global.')
	mut names := ['BYTES_PER_ELEMENT', 'from', 'of', 'prototype']
	if name == 'Uint8Array' {
		names << ['fromBase64', 'fromHex']
	}
	return names
}

fn typed_array_constructor_species_key(value Value, key string) bool {
	return typed_array_constructor_virtual_species_key(value, key)
		&& !stored_own_property_exists(value, key) && !lazy_own_property_deleted(value, key)
}

fn typed_array_constructor_virtual_species_key(value Value, key string) bool {
	return value.kind == .native_func && is_typed_array_native(value.text)
		&& key == symbol_species_property_key
}

fn typed_array_prototype_is_reference(value Value) bool {
	if value.kind != .object || !value.text.ends_with('.prototype') {
		return false
	}
	name := value.text.all_before('.prototype')
	if !is_typed_array_constructor(name) {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:${name}.prototype'
}

fn typed_array_prototype_reference_name(value Value) string {
	return value.text.all_before('.prototype')
}

fn typed_array_prototype_reference_property_value(value Value, key string) Value {
	name := typed_array_prototype_reference_name(value)
	return typed_array_instance_prototype_property_value(name, key)
}

fn typed_array_prototype_reference_has_property(value Value, key string) bool {
	name := typed_array_prototype_reference_name(value)
	return typed_array_instance_has_prototype_property(name, key)
}

fn typed_array_instance_prototype_property_value(name string, key string) Value {
	if key == 'BYTES_PER_ELEMENT' {
		return number_value(typed_array_bytes(name))
	}
	if key == 'constructor' {
		return global_native_function(name)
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

fn typed_array_prototype_reference_property_names() []string {
	return [
		'BYTES_PER_ELEMENT',
		'constructor',
		'buffer',
		'byteLength',
		'byteOffset',
		'at',
		'copyWithin',
		'entries',
		'every',
		'fill',
		'filter',
		'find',
		'findIndex',
		'findLast',
		'findLastIndex',
		'forEach',
		'includes',
		'indexOf',
		'join',
		'keys',
		'lastIndexOf',
		'map',
		'reduce',
		'reduceRight',
		'reverse',
		'set',
		'slice',
		'some',
		'sort',
		'subarray',
		'toLocaleString',
		'toReversed',
		'toSorted',
		'values',
		'with',
	]
}
