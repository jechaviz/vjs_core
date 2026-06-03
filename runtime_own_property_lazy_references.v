module veloscript_core

fn lazy_reference_object_own_property(base Value, key string) OwnProperty {
	if collection_prototype_is_reference(base) {
		return collection_prototype_own_property(base, key)
	}
	value := lazy_reference_object_property_value(base, key)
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

fn lazy_reference_object_property_value(base Value, key string) Value {
	if collection_prototype_is_reference(base) {
		return collection_prototype_reference_property_value(base, key)
	}
	if promise_prototype_is_reference(base) {
		return promise_prototype_reference_property_value(base, key)
	}
	if regexp_prototype_is_reference(base) {
		return regexp_prototype_reference_property_value(base, key)
	}
	if function_prototype_is_reference(base) {
		return function_prototype_reference_property_value(base, key)
	}
	if string_prototype_is_reference(base) {
		return string_prototype_reference_property_value(key)
	}
	if number_prototype_is_reference(base) {
		return number_prototype_reference_property_value(base, key)
	}
	if boolean_prototype_is_reference(base) {
		return boolean_prototype_reference_property_value(key)
	}
	if object_prototype_is_reference(base) {
		return object_prototype_reference_property_value(base, key)
	}
	if date_prototype_is_reference(base) {
		return date_prototype_reference_property_value(key)
	}
	return undefined_value()
}
