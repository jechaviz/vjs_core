module veloscript_core

fn function_prototype_own_property(base Value, key string) OwnProperty {
	if !function_prototype_is_reference(base) || lazy_own_property_deleted(base, key) {
		return OwnProperty{}
	}
	if function_prototype_restricted_accessor_name(key) {
		thrower := restricted_function_thrower_value()
		return OwnProperty{
			exists:       true
			get:          thrower
			set:          thrower
			configurable: true
			accessor:     true
		}
	}
	value := function_prototype_reference_property_value(base, key)
	if value.kind == .undefined {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        value
		writable:     function_prototype_property_writable(key)
		configurable: function_prototype_property_configurable(key)
	}
}

fn function_prototype_property_writable(key string) bool {
	return key != function_symbol_has_instance_key()
}

fn function_prototype_property_configurable(key string) bool {
	return key != function_symbol_has_instance_key()
}
