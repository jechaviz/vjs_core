module veloscript_core

struct TypedArrayGetOutcome {
	found bool
	value Value
}

fn (mut runtime Runtime) typed_array_get_property(view Value, key string, receiver Value) !Value {
	if !is_typed_array_value(view) {
		return runtime.object_get_property_value_with_receiver(view, key, receiver)
	}
	if key == 'length' {
		return number_value(runtime.typed_array_current_length(view))
	}
	if numeric_index := typed_array_canonical_numeric_index_string(key) {
		if !runtime.typed_array_is_valid_integer_index(view, numeric_index) {
			return undefined_value()
		}
		return runtime.typed_array_property_index_value(view, int(numeric_index.value))
	}
	return runtime.object_get_property_value_with_receiver(view, key, receiver)
}

fn (mut runtime Runtime) typed_array_default_prototype_get(name string, key string, receiver Value) !TypedArrayGetOutcome {
	if prototype := runtime.live_typed_array_constructor_prototype(name) {
		outcome := runtime.typed_array_prototype_get(prototype, key, receiver)!
		if outcome.found {
			return outcome
		}
	}
	intrinsic_reference :=
		runtime.live_identity_value(builtin_typed_array_intrinsic_prototype_reference())
	mut outcome := runtime.typed_array_prototype_get(intrinsic_reference, key, receiver)!
	if outcome.found {
		return outcome
	}
	intrinsic := runtime.current_constructor_prototype('TypedArray',
		builtin_typed_array_intrinsic_prototype_object())
	outcome = runtime.typed_array_prototype_get(intrinsic, key, receiver)!
	if outcome.found {
		return outcome
	}
	outcome = runtime.typed_array_prototype_get(builtin_typed_array_intrinsic_prototype_object(),
		key, receiver)!
	if outcome.found {
		return outcome
	}
	specific := runtime.current_constructor_prototype(name,
		builtin_typed_array_prototype_object(name))
	return runtime.typed_array_prototype_get(specific, key, receiver)
}

fn (mut runtime Runtime) typed_array_prototype_get(prototype Value, key string, receiver Value) !TypedArrayGetOutcome {
	value := runtime.object_get_property_value_with_receiver(prototype, key, receiver)!
	if value.kind == .undefined && !runtime.has_property_runtime(prototype, key)! {
		return TypedArrayGetOutcome{}
	}
	return TypedArrayGetOutcome{
		found: true
		value: value
	}
}
