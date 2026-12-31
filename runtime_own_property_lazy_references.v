module vjs_core

fn lazy_reference_object_own_property(base Value, key string) OwnProperty {
	if lazy_own_property_deleted(base, key) {
		return OwnProperty{}
	}
	if collection_prototype_is_reference(base) {
		return collection_prototype_own_property(base, key)
	}
	if disposable_stack_prototype_is_reference(base) {
		return disposable_stack_prototype_own_property(base, key)
	}
	if error_prototype_is_reference(base) {
		return error_prototype_own_property(base, key)
	}
	if function_prototype_is_reference(base) {
		return function_prototype_own_property(base, key)
	}
	if bigint_prototype_is_reference(base) {
		return bigint_prototype_own_property(base, key)
	}
	if boolean_prototype_is_reference(base) {
		return boolean_prototype_own_property(base, key)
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
	if lazy_own_property_deleted(base, key) {
		return undefined_value()
	}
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
	if iterator_prototype_is_reference(base) {
		return iterator_prototype_reference_property_value(base, key)
	}
	if string_prototype_is_reference(base) {
		return string_prototype_reference_property_value_for_value(base, key)
	}
	if number_prototype_is_reference(base) {
		return number_prototype_reference_property_value(base, key)
	}
	if bigint_prototype_is_reference(base) {
		return bigint_prototype_reference_property_value(base, key)
	}
	if boolean_prototype_is_reference(base) {
		return boolean_prototype_reference_property_value(base, key)
	}
	if symbol_prototype_is_reference(base) {
		return symbol_prototype_reference_property_value(base, key)
	}
	if object_prototype_is_reference(base) {
		return object_prototype_reference_property_value(base, key)
	}
	if date_prototype_is_reference(base) {
		return date_prototype_reference_property_value(base, key)
	}
	if disposable_stack_prototype_is_reference(base) {
		return disposable_stack_prototype_reference_property_value(base, key)
	}
	if error_prototype_is_reference(base) {
		return error_prototype_reference_property_value(base, key)
	}
	// Temporal methods exist only on demand: `X.prototype.method` needs them here too
	if temporal_duration_prototype_is_reference(base) {
		return temporal_duration_prototype_reference_property_value(key)
	}
	if temporal_zoned_date_time_prototype_is_reference(base) {
		return temporal_zoned_date_time_prototype_reference_property_value(key)
	}
	if weak_ref_prototype_is_reference(base) {
		return weak_ref_prototype_property_value(base, key)
	}
	return undefined_value()
}

fn lazy_reference_object_has_property(base Value, key string) bool {
	if lazy_own_property_deleted(base, key) {
		return false
	}
	if collection_prototype_is_reference(base) {
		return collection_prototype_reference_has_property(base, key)
	}
	if promise_prototype_is_reference(base) {
		return promise_prototype_reference_has_property(base, key)
	}
	if regexp_prototype_is_reference(base) {
		return regexp_prototype_reference_has_property(base, key)
	}
	if function_prototype_is_reference(base) {
		return function_prototype_reference_has_property(base, key)
	}
	if iterator_prototype_is_reference(base) {
		return iterator_prototype_reference_has_property(base, key)
	}
	if string_prototype_is_reference(base) {
		return string_prototype_reference_has_property(key)
	}
	if number_prototype_is_reference(base) {
		return number_prototype_reference_has_property(base, key)
	}
	if bigint_prototype_is_reference(base) {
		return bigint_prototype_reference_has_property(base, key)
	}
	if boolean_prototype_is_reference(base) {
		return boolean_prototype_reference_has_property(base, key)
	}
	if symbol_prototype_is_reference(base) {
		return symbol_prototype_reference_has_property(base, key)
	}
	if object_prototype_is_reference(base) {
		return object_prototype_reference_has_property(base, key)
	}
	if date_prototype_is_reference(base) {
		return date_prototype_reference_has_property(base, key)
	}
	if disposable_stack_prototype_is_reference(base) {
		return disposable_stack_prototype_reference_has_property(base, key)
	}
	if error_prototype_is_reference(base) {
		return error_prototype_reference_has_property(base, key)
	}
	return false
}
