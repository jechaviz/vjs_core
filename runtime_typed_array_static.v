module veloscript_core

import math

fn is_typed_array_static_native(name string) bool {
	if name.starts_with('TypedArray.') {
		return is_typed_array_static_method(name.all_after('TypedArray.'))
	}
	for owner in typed_array_constructor_names {
		if name.starts_with('${owner}.') {
			return is_typed_array_static_method(name.all_after('${owner}.'))
		}
	}
	return false
}

fn is_typed_array_static_method(method string) bool {
	return method in ['from', 'of', 'fromHex', 'fromBase64']
}

fn (mut runtime Runtime) call_typed_array_static_values(name string, values []Value) !Value {
	return runtime.call_typed_array_static_values_with_this(name, values, undefined_value())
}

fn (mut runtime Runtime) call_typed_array_static_values_with_this(name string, values []Value, this_arg Value) !Value {
	owner := typed_array_static_owner(name)
	method := typed_array_static_method(name, owner)
	return match method {
		'from' {
			runtime.typed_array_from_static_values(values, this_arg)!
		}
		'of' {
			runtime.typed_array_of_static_values(values, this_arg)!
		}
		'fromHex' {
			if owner != 'Uint8Array' {
				return error('unsupported ${owner}.${method}')
			}
			mut text := ''
			if values.len > 0 {
				text = to_js_string(values[0])
			}
			uint8_array_from_hex_value(text)!
		}
		'fromBase64' {
			if owner != 'Uint8Array' {
				return error('unsupported ${owner}.${method}')
			}
			mut text := ''
			if values.len > 0 {
				text = to_js_string(values[0])
			}
			uint8_array_from_base64_value(text)!
		}
		else {
			error('unsupported ${owner}.${method}')
		}
	}
}

fn typed_array_static_owner(name string) string {
	for owner in typed_array_constructor_names {
		if name.starts_with('${owner}.') {
			return owner
		}
	}
	return ''
}

fn typed_array_static_method(name string, owner string) string {
	if name.starts_with('TypedArray.') {
		return name.all_after('TypedArray.')
	}
	if owner != '' {
		return name.all_after('${owner}.')
	}
	return name
}

fn (mut runtime Runtime) typed_array_from_static_values(values []Value, constructor Value) !Value {
	if !runtime.reflect_is_constructor_value(constructor)
		&& !typed_array_static_is_intrinsic_constructor(constructor) {
		return runtime.throw_type_error('TypedArray.from this value is not a typed array constructor')
	}
	if values.len == 0 {
		return runtime.throw_type_error('TypedArray.from requires a source')
	}
	mapper := if values.len > 1 { values[1] } else { undefined_value() }
	has_mapper := mapper.kind != .undefined
	if has_mapper && !is_callable(mapper) {
		return runtime.throw_type_error('TypedArray.from mapper is not callable')
	}
	this_arg := if values.len > 2 { values[2] } else { undefined_value() }
	source := values[0]
	if source.kind == .undefined || source.kind == .null {
		return runtime.throw_type_error('TypedArray.from source is null or undefined')
	}
	iterator_method := runtime.typed_array_from_iterator_method(source)!
	if runtime.throwing {
		return undefined_value()
	}
	if iterator_method.kind != .undefined {
		items := runtime.typed_array_from_iterator_items(source, iterator_method)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.typed_array_from_materialize(constructor, items, mapper, has_mapper,
			this_arg)
	}
	length := runtime.typed_array_from_array_like_length(source)!
	if runtime.throwing {
		return undefined_value()
	}
	target := runtime.typed_array_from_create_target(constructor, length)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_from_array_like_into(target, source, length, mapper, has_mapper,
		this_arg)
}

fn (mut runtime Runtime) typed_array_of_static_values(values []Value, constructor Value) !Value {
	if !runtime.reflect_is_constructor_value(constructor)
		|| typed_array_static_is_intrinsic_constructor(constructor) {
		return runtime.throw_type_error('TypedArray.of this value is not a typed array constructor')
	}
	return runtime.typed_array_from_materialize(constructor, values, undefined_value(), false,
		undefined_value())
}

fn typed_array_static_is_intrinsic_constructor(constructor Value) bool {
	return constructor.kind == .native_func && constructor.text == 'Global.TypedArray'
}

fn (mut runtime Runtime) typed_array_from_iterator_method(source Value) !Value {
	iterator_method := runtime.object_get_property_value(source,
		property_key(symbol_iterator_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if iterator_method.kind == .undefined || iterator_method.kind == .null {
		return undefined_value()
	}
	if !is_callable(iterator_method) {
		runtime.throw_type_error('TypedArray.from @@iterator method is not callable')
		return undefined_value()
	}
	return iterator_method
}

fn (mut runtime Runtime) typed_array_from_iterator_items(source Value, iterator_method Value) ![]Value {
	iterator := runtime.call_callable_value_preserving_this_update(iterator_method, [], source)!
	runtime.sync_last_call_function_closure_to_live_bindings()
	if runtime.throwing {
		return []
	}
	mut record := runtime.iterator_direct_record(iterator)!
	if runtime.throwing {
		return []
	}
	mut items := []Value{}
	for {
		step := runtime.iterator_step_value(record)!
		record = IteratorDirectRecord{
			iterator: record.iterator
			next:     step.next
		}
		if runtime.throwing {
			return []
		}
		if step.done {
			break
		}
		runtime.guard_array_next_item(items.len, 'typed array iterator source materialization')!
		items << step.value
	}
	return items
}

fn (mut runtime Runtime) typed_array_from_array_like_length(source Value) !int {
	length_value := runtime.object_get_property_value(source, 'length')!
	if runtime.throwing {
		return 0
	}
	number := runtime.to_number_value(length_value)!
	if runtime.throwing {
		return 0
	}
	if is_nan_number(number) || number <= 0 {
		return 0
	}
	if !is_finite_number(number) {
		runtime.throw_js_error('RangeError', 'TypedArray.from length is out of range')
		return 0
	}
	length := int(math.trunc(number))
	runtime.guard_array_items(length, 'typed array source materialization')!
	if runtime.throwing {
		return 0
	}
	return length
}

fn (mut runtime Runtime) typed_array_from_materialize(constructor Value, items []Value, mapper Value, has_mapper bool, this_arg Value) !Value {
	target := runtime.typed_array_from_create_target(constructor, items.len)!
	if runtime.throwing {
		return undefined_value()
	}
	mut result := target
	for index, item in items {
		value := runtime.typed_array_from_mapped_value(item, index, mapper, has_mapper, this_arg)!
		if runtime.throwing {
			return undefined_value()
		}
		result = runtime.typed_array_from_write_value(result, index, value)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}

fn (mut runtime Runtime) typed_array_from_array_like_into(target Value, source Value, length int, mapper Value, has_mapper bool, this_arg Value) !Value {
	mut result := target
	for index in 0 .. length {
		item := runtime.object_get_property_value(source, index.str())!
		if runtime.throwing {
			return undefined_value()
		}
		value := runtime.typed_array_from_mapped_value(item, index, mapper, has_mapper, this_arg)!
		if runtime.throwing {
			return undefined_value()
		}
		result = runtime.typed_array_from_write_value(result, index, value)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}

fn (mut runtime Runtime) typed_array_from_mapped_value(item Value, index int, mapper Value, has_mapper bool, this_arg Value) !Value {
	if !has_mapper {
		return item
	}
	return runtime.array_from_mapped_item(item, index, mapper, this_arg)
}

fn (mut runtime Runtime) typed_array_from_create_target(constructor Value, length int) !Value {
	if typed_array_static_is_intrinsic_constructor(constructor) {
		return runtime.throw_type_error('TypedArray.from this value is not a typed array constructor')
	}
	if !runtime.reflect_is_constructor_value(constructor) {
		return runtime.throw_type_error('TypedArray.from this value is not a constructor')
	}
	mut result := if constructor.kind == .native_func && is_typed_array_native(constructor.text) {
		runtime.typed_array_constructor_values(constructor.text.all_after('Global.'), [
			number_value(length),
		])!
	} else {
		runtime.reflect_construct_target(constructor, [number_value(length)], constructor)!
	}
	if runtime.throwing {
		return undefined_value()
	}
	if !is_typed_array_value(result) {
		return runtime.throw_type_error('TypedArray.from constructor did not return a TypedArray')
	}
	runtime.typed_array_validate_write_target(result, 'TypedArray.from')!
	if runtime.throwing {
		return undefined_value()
	}
	if runtime.typed_array_current_length(result) < length {
		return runtime.throw_type_error('TypedArray.from constructor result is too short')
	}
	result = runtime.typed_array_with_owned_buffer(result)
	return result
}

fn (mut runtime Runtime) typed_array_from_write_value(target Value, index int, value Value) !Value {
	return runtime.typed_array_set_current_index(target, index, value)
}
