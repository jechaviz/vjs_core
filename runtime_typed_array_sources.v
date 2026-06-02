module veloscript_core

fn (mut runtime Runtime) typed_array_from_iterable_value(name string, source Value) !Value {
	if is_typed_array_value(source) {
		runtime.typed_array_validate_read_target(source, 'TypedArray constructor source')!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.typed_array_from_array_like_source(name, source,
			runtime.typed_array_current_length(source))
	}
	if runtime.typed_array_plain_array_source_uses_default_iterator(source) {
		return runtime.typed_array_from_array_like_source(name, source,
			array_logical_length(source))
	}
	items := runtime.typed_array_source_items_value(source)!
	if runtime.throwing {
		return undefined_value()
	}
	mut values := []Value{cap: items.len}
	for item in items {
		values << runtime.typed_array_coerce_element(name, item)!
	}
	return typed_array_value_owned(name, values)
}

fn (mut runtime Runtime) typed_array_from_array_like_source(name string, source Value, count int) !Value {
	runtime.guard_array_items(count, 'typed array source materialization')!
	mut values := []Value{cap: count}
	for index in 0 .. count {
		item := if is_typed_array_value(source) {
			runtime.typed_array_current_index_value(source, index)!
		} else {
			runtime.object_get_property_value(source, index.str())!
		}
		if runtime.throwing {
			return undefined_value()
		}
		values << runtime.typed_array_coerce_element(name, item)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return typed_array_value_owned(name, values)
}

fn (mut runtime Runtime) typed_array_source_items_value(source Value) ![]Value {
	iterator_method := runtime.typed_array_source_iterator_method(source)!
	if runtime.throwing {
		return []
	}
	if typed_array_array_source_uses_fast_path(runtime, source, iterator_method) {
		return runtime.typed_array_array_like_items(source, array_logical_length(source))
	}
	if iterator_method.kind != .undefined {
		return runtime.typed_array_iterator_items(source, iterator_method)
	}
	count := runtime.typed_array_array_like_length(source)!
	return runtime.typed_array_array_like_items(source, count)
}

fn (mut runtime Runtime) typed_array_source_iterator_method(source Value) !Value {
	method := runtime.object_get_property_value(source, property_key(symbol_iterator_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if method.is_nullish() {
		return undefined_value()
	}
	if !is_callable(method) {
		runtime.throw_type_error('TypedArray source @@iterator method is not callable')
		return undefined_value()
	}
	return method
}

fn (runtime Runtime) typed_array_plain_array_source_uses_default_iterator(source Value) bool {
	if source.kind != .array || source.text == 'Arguments' || is_typed_array_value(source) {
		return false
	}
	iterator_key := property_key(symbol_iterator_value())
	if iterator_key in source.fields || iterator_key in source.hidden
		|| accessor_get_key(iterator_key) in source.hidden
		|| accessor_set_key(iterator_key) in source.hidden {
		return false
	}
	prototype := array_stored_prototype(source) or { return false }
	if !array_prototype_reference_is_live_default(prototype) {
		return false
	}
	current := runtime.current_constructor_prototype('Array', builtin_array_prototype_reference())
	if !array_prototype_reference_is_live_default(current)
		|| lazy_own_property_deleted(current, iterator_key)
		|| accessor_get_key(iterator_key) in current.hidden
		|| accessor_set_key(iterator_key) in current.hidden {
		return false
	}
	if value := current.fields[iterator_key] {
		return is_native_builtin_value(value, 'Array.prototype.values')
	}
	if value := current.hidden[iterator_key] {
		return is_native_builtin_value(value, 'Array.prototype.values')
	}
	return typed_array_default_array_iterator_next_is_native(runtime)
}

fn typed_array_array_source_uses_fast_path(runtime Runtime, source Value, iterator_method Value) bool {
	if source.kind != .array || is_typed_array_value(source)
		|| !is_native_builtin_value(iterator_method, 'Array.prototype.values') {
		return false
	}
	return typed_array_default_array_iterator_next_is_native(runtime)
}

fn typed_array_default_array_iterator_next_is_native(runtime Runtime) bool {
	prototype :=
		runtime.live_identity_value(array_iterator_prototype_object(iterator_prototype_hidden(iterator_prototype_unbound_slot)))
	next := object_property_lookup(prototype, 'next')
	return is_native_builtin_value(next, iterator_next_native)
}

fn (mut runtime Runtime) typed_array_iterator_items(source Value, iterator_method Value) ![]Value {
	iterator := runtime.call_callable_value_preserving_this_update(iterator_method, [], source)!
	runtime.sync_last_call_function_closure_to_live_bindings()
	if runtime.throwing {
		return []
	}
	if !iterator_concat_is_object(iterator) {
		runtime.throw_type_error('iterator is not an object')
		return []
	}
	if typed_array_source_uses_live_array_iterator_next(iterator) {
		prototype := runtime.live_identity_value(object_prototype_value(iterator))
		next := runtime.object_get_property_value(prototype, 'next')!
		if runtime.throwing {
			return []
		}
		if !is_callable(next) {
			runtime.throw_type_error('iterator next method is not callable')
			return []
		}
		return runtime.iterator_object_items_with_next(iterator, next)
	}
	return runtime.iterator_object_items(iterator)
}

fn typed_array_source_uses_live_array_iterator_next(iterator Value) bool {
	prototype := object_prototype_value(iterator)
	identity := object_identity(prototype) or { return false }
	return identity == 'object:ArrayIteratorPrototype'
}

fn (mut runtime Runtime) typed_array_array_like_length(source Value) !int {
	length_value := runtime.object_get_property_value(source, 'length')!
	if runtime.throwing {
		return 0
	}
	length_number := runtime.array_like_length_from_value(length_value)!
	if runtime.throwing {
		return 0
	}
	if length_number > max_host_index_integer {
		runtime.throw_js_error('RangeError', 'TypedArray source length out of range')
		return 0
	}
	return int(length_number)
}

fn (mut runtime Runtime) typed_array_array_like_items(source Value, count int) ![]Value {
	runtime.guard_array_items(count, 'typed array source materialization')!
	if runtime.throwing {
		return []
	}
	mut items := []Value{cap: count}
	for index in 0 .. count {
		item := runtime.object_get_property_value(source, index.str())!
		if runtime.throwing {
			return items
		}
		items << item
	}
	return items
}
