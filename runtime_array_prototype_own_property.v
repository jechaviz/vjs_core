module veloscript_core

fn array_prototype_reference_own_property(base Value, key string) OwnProperty {
	if !array_prototype_reference_has_own_property(base, key) {
		return OwnProperty{}
	}
	return OwnProperty{
		exists:       true
		value:        array_prototype_reference_property_value(key)
		writable:     true
		configurable: true
	}
}

fn array_prototype_reference_has_own_property(base Value, key string) bool {
	return base.kind == .array && array_prototype_reference_is_live_default(base)
		&& !lazy_own_property_deleted(base, key) && array_prototype_reference_has_property(key)
}

fn append_array_prototype_reference_symbol_keys(base Value, mut keys []string, mut index map[string]bool) {
	for key in [property_key(symbol_iterator_value()), property_key(symbol_unscopables_value())] {
		if array_prototype_reference_has_own_property(base, key) {
			append_unique_property_key(mut keys, key, mut index)
		}
	}
}
