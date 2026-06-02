module veloscript_core

fn typed_array_intrinsic_prototype_own_property(base Value, key string) OwnProperty {
	if !typed_array_intrinsic_prototype_is_reference(base) {
		return OwnProperty{}
	}
	if key in ['buffer', 'byteLength', 'byteOffset', property_key(symbol_to_string_tag_value())] {
		getter_key := if key == property_key(symbol_to_string_tag_value()) {
			accessor_get_key(key)
		} else {
			key
		}
		return OwnProperty{
			exists:       true
			get:          typed_array_intrinsic_prototype_reference_property_value(getter_key)
			set:          undefined_value()
			configurable: true
			accessor:     true
		}
	}
	value := typed_array_intrinsic_prototype_reference_property_value(key)
	if value.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        value
		writable:     true
		configurable: true
	}
}
