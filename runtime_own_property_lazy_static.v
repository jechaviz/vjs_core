module veloscript_core

fn lazy_static_object_own_property(base Value, key string) OwnProperty {
	value := lazy_static_object_property_value(base, key)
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

fn lazy_static_object_property_value(base Value, key string) Value {
	if math_object_is_lazy(base) {
		return math_object_property_value(key)
	}
	if reflect_object_is_lazy(base) {
		return reflect_object_property_value(key)
	}
	if atomics_object_is_lazy(base) {
		return atomics_object_property_value(key)
	}
	if json_object_is_lazy(base) {
		return json_object_property_value(key)
	}
	if test262_object_is_lazy(base) {
		return test262_object_property_value(key)
	}
	return undefined_value()
}
