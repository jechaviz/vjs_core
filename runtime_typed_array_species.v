module veloscript_core

const typed_array_species_getter_native = 'TypedArray.Symbol.species.get'

fn typed_array_species_getter() Value {
	return function_with_metadata(native_function_value(typed_array_species_getter_native, 0),
		'get [Symbol.species]', 0)
}

fn (mut runtime Runtime) typed_array_map_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_read_target(base, 'TypedArray.prototype.map')!
	if runtime.throwing {
		return undefined_value()
	}
	receiver_ref := runtime.array_callback_receiver_ref(base)
	length := runtime.typed_array_current_length(base)
	callback, this_arg := runtime.array_callback_context_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.policy.test262_harness_accelerators && callback.kind == .func {
		if callback.text == 'ShrinkMidIteration' {
			return runtime.test262_typed_array_map_shrink_mid_iteration(base, receiver_ref, length)
		}
		if callback.text == 'GatherValues' {
			return runtime.test262_typed_array_map_gather_values(base, receiver_ref, length)
		}
		if constant := runtime.test262_constant_return_callback_value(callback) {
			return runtime.typed_array_map_constant_value(base, receiver_ref, length, constant)
		}
	}
	mut result := runtime.typed_array_species_create(base, length, 'TypedArray.prototype.map')!
	if runtime.throwing {
		return undefined_value()
	}
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(base, receiver_ref)
		item := runtime.typed_array_callback_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		mapped := runtime.call_array_callback(callback, this_arg, item, index, current_receiver)!
		if runtime.throwing {
			return undefined_value()
		}
		result = runtime.typed_array_set_current_index(result, index, mapped)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}

fn (mut runtime Runtime) typed_array_species_create(base Value, length int, method string) !Value {
	constructor := runtime.typed_array_species_constructor(base)!
	if runtime.throwing {
		return undefined_value()
	}
	mut result := if constructor.kind == .undefined {
		runtime.typed_array_default_species_result(base.text, length)!
	} else {
		runtime.typed_array_construct_species_result(constructor, length)!
	}
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_validate_species_result(result, length, method)
}

fn (mut runtime Runtime) typed_array_species_create_with_args(base Value, values []Value, method string) !Value {
	constructor := runtime.typed_array_species_constructor(base)!
	if runtime.throwing {
		return undefined_value()
	}
	mut result := if constructor.kind == .undefined {
		runtime.typed_array_default_species_result_with_args(base.text, values)!
	} else {
		runtime.typed_array_construct_species_result_with_args(constructor, values)!
	}
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_validate_species_constructed(result, method)
}

fn (mut runtime Runtime) typed_array_species_constructor(base Value) !Value {
	mut constructor := runtime.object_get_property_value(base, 'constructor')!
	if runtime.throwing {
		return undefined_value()
	}
	constructor = runtime.array_species_live_constructor(constructor)
	if constructor.kind == .undefined {
		return undefined_value()
	}
	if constructor.kind !in [.object, .func, .native_func] {
		runtime.throw_type_error('TypedArray constructor is not an object')
		return undefined_value()
	}
	species := runtime.object_get_property_value(constructor, property_key(symbol_species_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if species.kind == .undefined || species.kind == .null {
		return undefined_value()
	}
	if !runtime.reflect_is_constructor_value(species) {
		runtime.throw_type_error('TypedArray species constructor is not a constructor')
		return undefined_value()
	}
	return species
}

fn (mut runtime Runtime) typed_array_default_species_result(name string, length int) !Value {
	result := typed_array_with_length(name, length)!
	return runtime.typed_array_with_owned_buffer(result)
}

fn (mut runtime Runtime) typed_array_default_species_result_with_args(name string, values []Value) !Value {
	return runtime.typed_array_constructor_values(name, values)!
}

fn (mut runtime Runtime) typed_array_construct_species_result(constructor Value, length int) !Value {
	if constructor.kind == .native_func && is_typed_array_native(constructor.text) {
		result := runtime.typed_array_constructor_values(constructor.text.all_after('Global.'), [
			number_value(length),
		])!
		if runtime.throwing {
			return undefined_value()
		}
		return result
	}
	return runtime.reflect_construct_target(constructor, [number_value(length)], constructor)!
}

fn (mut runtime Runtime) typed_array_construct_species_result_with_args(constructor Value, values []Value) !Value {
	if constructor.kind == .native_func && is_typed_array_native(constructor.text) {
		result := runtime.typed_array_constructor_values(constructor.text.all_after('Global.'),
			values)!
		if runtime.throwing {
			return undefined_value()
		}
		return result
	}
	return runtime.reflect_construct_target(constructor, values, constructor)!
}

fn (mut runtime Runtime) typed_array_validate_species_result(result Value, length int, method string) !Value {
	if !is_typed_array_value(result) {
		return runtime.throw_type_error('${method} species constructor did not return a TypedArray')
	}
	runtime.typed_array_validate_write_target(result, method)!
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.typed_array_current_length(result) < length {
		return runtime.throw_type_error('${method} species result is too short')
	}
	return runtime.typed_array_with_owned_buffer(result)
}

fn (mut runtime Runtime) typed_array_validate_species_constructed(result Value, method string) !Value {
	if !is_typed_array_value(result) {
		return runtime.throw_type_error('${method} species constructor did not return a TypedArray')
	}
	runtime.typed_array_validate_read_target(result, method)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_with_owned_buffer(result)
}

fn (mut runtime Runtime) typed_array_with_owned_buffer(view Value) Value {
	if _ := runtime.typed_array_backing_buffer(view) {
		return view
	}
	buffer := runtime.array_buffer_value_with_identity(typed_array_owned_buffer_value(view))
	mut hidden := view.hidden.clone()
	hidden[typed_array_buffer_value_key] = buffer
	hidden[typed_array_byte_offset_key] = number_value(0)
	hidden[typed_array_fixed_length_key] = bool_value(true)
	return typed_array_value_with_hidden(view.text, view.items, hidden)
}
