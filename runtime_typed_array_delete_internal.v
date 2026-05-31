module veloscript_core

struct TypedArrayDeleteOutcome {
	handled        bool
	ok             bool
	target         Value
	target_updated bool
}

fn (mut runtime Runtime) typed_array_delete_property(target Value, key string) !TypedArrayDeleteOutcome {
	if !is_typed_array_value(target) {
		return TypedArrayDeleteOutcome{}
	}
	if numeric_index := typed_array_canonical_numeric_index_string(key) {
		if runtime.typed_array_backing_buffer_is_detached(target) {
			return TypedArrayDeleteOutcome{
				handled: true
				ok:      true
			}
		}
		if !runtime.typed_array_is_valid_integer_index(target, numeric_index) {
			return TypedArrayDeleteOutcome{
				handled: true
				ok:      true
			}
		}
		return TypedArrayDeleteOutcome{
			handled: true
		}
	}
	return typed_array_delete_ordinary_property(target, key)
}

fn (runtime Runtime) typed_array_backing_buffer_is_detached(target Value) bool {
	if buffer := runtime.typed_array_backing_buffer(target) {
		return runtime.array_buffer_is_detached(buffer)
	}
	return false
}

fn typed_array_delete_ordinary_property(target Value, key string) TypedArrayDeleteOutcome {
	property := typed_array_ordinary_own_property(target, key)
	if property.exists && !property.configurable {
		return TypedArrayDeleteOutcome{
			handled: true
		}
	}
	if !property.exists {
		return TypedArrayDeleteOutcome{
			handled: true
			ok:      true
		}
	}
	mut fields := target.fields.clone()
	mut hidden := target.hidden.clone()
	delete_property_storage(mut fields, mut hidden, key)
	return TypedArrayDeleteOutcome{
		handled:        true
		ok:             true
		target:         value_with_own_properties(target, fields, hidden)
		target_updated: true
	}
}

fn typed_array_ordinary_own_property(target Value, key string) OwnProperty {
	getter := target.hidden[accessor_get_key(key)] or { undefined_value() }
	setter := target.hidden[accessor_set_key(key)] or { undefined_value() }
	if getter.kind != .undefined || setter.kind != .undefined {
		return OwnProperty{
			exists:       true
			get:          getter
			set:          setter
			enumerable:   property_descriptor_enumerable(target, key, false)
			configurable: property_descriptor_configurable(target, key, true)
			accessor:     true
		}
	}
	if key in target.fields {
		return OwnProperty{
			exists:       true
			value:        target.fields[key]
			writable:     property_descriptor_writable(target, key)
			enumerable:   true
			configurable: property_descriptor_configurable(target, key, true)
		}
	}
	if key in target.hidden && !is_internal_storage_key(key) {
		return OwnProperty{
			exists:       true
			value:        target.hidden[key]
			writable:     property_descriptor_writable(target, key)
			enumerable:   property_descriptor_enumerable(target, key, false)
			configurable: property_descriptor_configurable(target, key, true)
		}
	}
	return OwnProperty{}
}
