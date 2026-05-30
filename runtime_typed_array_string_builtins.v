module veloscript_core

fn (mut runtime Runtime) typed_array_to_locale_string(base Value) !Value {
	return runtime.typed_array_to_locale_string_values(base)
}

fn (mut runtime Runtime) typed_array_to_locale_string_values(base Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.toLocaleString')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.array_to_locale_string_values(base)
}
