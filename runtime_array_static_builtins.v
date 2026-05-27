module veloscript_core

import math

fn (mut runtime Runtime) call_array_static(name string, args []Expr) !Value {
	return runtime.call_array_static_values(name, runtime.eval_argument_values(args)!)
}

fn is_array_static_name(name string) bool {
	return name in ['from', 'fromAsync', 'isArray', 'of']
}

fn (mut runtime Runtime) call_array_static_values(name string, values []Value) !Value {
	return runtime.call_array_static_values_with_this(name, values, undefined_value())
}

fn (mut runtime Runtime) call_array_static_values_with_this(name string, values []Value, this_arg Value) !Value {
	match name {
		'from' {
			return runtime.array_from_values_with_constructor(values, this_arg)
		}
		'fromAsync' {
			return runtime.array_from_async_values(values)
		}
		'of' {
			return runtime.array_from_constructed_result(values, this_arg, [
				number_value(values.len),
			])
		}
		'isArray' {
			if values.len == 0 {
				return bool_value(false)
			}
			is_array := runtime.is_ecmascript_array_value(values[0])
			if runtime.throwing {
				return undefined_value()
			}
			return bool_value(is_array)
		}
		else {
			return error('unsupported Array.${name}')
		}
	}
}

fn (mut runtime Runtime) is_ecmascript_array_value(value Value) bool {
	if value.kind == .proxy {
		if runtime.proxy_is_revoked(value) {
			runtime.throw_type_error('Proxy has been revoked')
			return false
		}
		return runtime.is_ecmascript_array_value(proxy_target(value))
	}
	return value.kind == .array && value.text != 'Arguments' && !is_typed_array_value(value)
}

fn (mut runtime Runtime) array_from_values(values []Value) !Value {
	return runtime.array_from_values_with_constructor(values, undefined_value())
}

fn (mut runtime Runtime) array_from_values_with_constructor(values []Value, constructor Value) !Value {
	if values.len == 0 {
		return runtime.array_from_constructed_result([], constructor, []Value{})!
	}
	uses_iterator := array_from_source_uses_iterator(values[0])
	items := runtime.array_from_source_items(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.guard_array_items(items.len, 'Array.from source')!
	if values.len < 2 || values[1].kind == .undefined {
		return runtime.array_from_constructed_result(items, constructor, array_from_constructor_args(uses_iterator,
			items.len))!
	}
	mapper := values[1]
	if mapper.kind != .func && mapper.kind != .native_func {
		return error('Array.from mapper must be callable')
	}
	this_arg := if values.len > 2 { values[2] } else { undefined_value() }
	mut mapped := []Value{cap: items.len}
	for index, item in items {
		mapped << runtime.call_callable_value(mapper, [item, number_value(index)], this_arg)!
	}
	return runtime.array_from_constructed_result(mapped, constructor, array_from_constructor_args(uses_iterator,
		mapped.len))!
}

fn array_from_constructor_args(uses_iterator bool, length int) []Value {
	if uses_iterator {
		return []Value{}
	}
	return [number_value(length)]
}

fn array_from_source_uses_iterator(source Value) bool {
	if is_array_like_source(source) {
		iterator_method := object_property_lookup(source, property_key(symbol_iterator_value()))
		return !iterator_method.is_nullish()
	}
	return true
}

fn (mut runtime Runtime) array_from_constructed_result(items []Value, constructor Value, constructor_args []Value) !Value {
	if !runtime.reflect_is_constructor_value(constructor)
		|| reflect_same_constructor(constructor, global_native_function('Array')) {
		return runtime.array_value(items)
	}
	if constructor.kind == .func {
		base := runtime.call_user_function_values(constructor, constructor_args,
			constructor_this_value(constructor), true)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.array_from_fill_constructed(base, items)!
	}
	if constructor.kind == .native_func && constructor.text == 'Global.Object' {
		return runtime.array_from_fill_constructed(object_value_with_hidden({}, {
			'constructor': constructor
		}, ''), items)
	}
	return runtime.array_value(items)
}

fn (mut runtime Runtime) array_from_fill_constructed(base Value, items []Value) !Value {
	mut result := base
	if base.kind == .array {
		result = array_value_preserve_metadata(base, items)
		for index in 0 .. items.len {
			runtime.array_validate_created_data_property(base, index.str())!
			if runtime.throwing {
				return undefined_value()
			}
		}
		return runtime.array_set_constructed_length_or_throw(result, items.len)
	}
	for index, item in items {
		result = runtime.array_create_data_property_or_throw(result, index.str(), item)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return runtime.array_set_constructed_length_or_throw(result, items.len)
}

fn (mut runtime Runtime) array_validate_created_data_property(base Value, key string) ! {
	property := own_property(base, key)
	if !base.extensible && !property.exists {
		runtime.throw_type_error('Array species result is not extensible')
		return
	}
	if property.exists && !property.configurable {
		runtime.throw_type_error('Array species result blocks created properties')
	}
}

fn (mut runtime Runtime) array_create_data_property_or_throw(base Value, key string, value Value) !Value {
	if base.kind == .proxy {
		return runtime.array_create_proxy_data_property_or_throw(base, key, value)
	}
	runtime.array_validate_created_data_property(base, key)!
	if runtime.throwing {
		return undefined_value()
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	fields[key] = value
	hidden.delete(key)
	hidden.delete(accessor_get_key(key))
	hidden.delete(accessor_set_key(key))
	hidden.delete(descriptor_writable_key(key))
	hidden.delete(descriptor_configurable_key(key))
	return value_with_own_properties(base, fields, hidden)
}

fn (mut runtime Runtime) array_create_proxy_data_property_or_throw(base Value, key string, value Value) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	handler := proxy_handler(base)
	trap := proxy_trap(handler, 'defineProperty')
	if is_proxy_trap_callable(trap) {
		descriptor := array_data_property_descriptor(value)
		success := runtime.call_callable_value(trap, [
			proxy_target(base),
			string_value(key),
			descriptor,
		], undefined_value())!
		if runtime.throwing {
			return undefined_value()
		}
		if !success.truthy() {
			return runtime.throw_type_error('Array species result proxy rejected created property')
		}
		return base
	}
	target := runtime.array_create_data_property_or_throw(proxy_target(base), key, value)!
	if runtime.throwing {
		return undefined_value()
	}
	return proxy_value_with_target(base, target)
}

fn array_data_property_descriptor(value Value) Value {
	return object_value({
		'value':        value
		'writable':     bool_value(true)
		'enumerable':   bool_value(true)
		'configurable': bool_value(true)
	})
}

fn (mut runtime Runtime) array_set_constructed_length_or_throw(base Value, length int) !Value {
	if base.kind == .proxy {
		return runtime.array_set_proxy_constructed_length_or_throw(base, length)
	}
	if base.kind == .array {
		return array_value_preserve_metadata_with_length_number(base, base.items, f64(length))
	}
	key := 'length'
	value := number_value(length)
	setter := object_property_lookup(base, accessor_set_key(key))
	if is_callable(setter) {
		runtime.call_callable_value(setter, [value], base)!
		if runtime.throwing {
			return undefined_value()
		}
		return base
	}
	if object_property_lookup(base, accessor_get_key(key)).kind != .undefined {
		return runtime.throw_type_error('Array species result length is read-only')
	}
	if !object_allows_property_write(base, key) {
		return runtime.throw_type_error('Array species result length is not writable')
	}
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	fields[key] = value
	hidden.delete(key)
	return value_with_own_properties(base, fields, hidden)
}

fn (mut runtime Runtime) array_set_proxy_constructed_length_or_throw(base Value, length int) !Value {
	if runtime.proxy_is_revoked(base) {
		return runtime.throw_type_error('Proxy has been revoked')
	}
	handler := proxy_handler(base)
	trap := proxy_trap(handler, 'set')
	if is_proxy_trap_callable(trap) {
		ok := runtime.call_callable_value(trap, [
			proxy_target(base),
			string_value('length'),
			number_value(length),
			base,
		], undefined_value())!
		if runtime.throwing {
			return undefined_value()
		}
		if !ok.truthy() {
			return runtime.throw_type_error('Array species result proxy rejected length')
		}
		return base
	}
	target := runtime.array_set_constructed_length_or_throw(proxy_target(base), length)!
	if runtime.throwing {
		return undefined_value()
	}
	return proxy_value_with_target(base, target)
}

fn (mut runtime Runtime) array_from_async_values(values []Value) !Value {
	slot := runtime.add_pending_promise_slot()
	result := runtime.array_from_async_collect(values) or {
		runtime.settle_promise(slot, error_object_value('TypeError', string_value(err.msg())), true)!
		return promise_value(slot)
	}
	if runtime.throwing {
		thrown := runtime.throw_value
		runtime.throwing = false
		runtime.throw_value = undefined_value()
		runtime.settle_promise(slot, thrown, true)!
		return promise_value(slot)
	}
	runtime.settle_promise(slot, result, false)!
	return promise_value(slot)
}

fn (mut runtime Runtime) array_from_async_collect(values []Value) !Value {
	if values.len == 0 {
		return array_value([])
	}
	items := runtime.array_from_source_items(values[0])!
	if runtime.throwing {
		return array_value([])
	}
	runtime.guard_array_items(items.len, 'Array.fromAsync source')!
	has_mapper := values.len > 1 && values[1].kind != .undefined
	mapper := if has_mapper { values[1] } else { undefined_value() }
	if has_mapper && !is_callable(mapper) {
		return error('Array.fromAsync mapper must be callable')
	}
	this_arg := if values.len > 2 { values[2] } else { undefined_value() }
	mut out := []Value{cap: items.len}
	for index, item in items {
		awaited := runtime.await_value(item)!
		if runtime.throwing {
			return array_value([])
		}
		mapped := if has_mapper {
			runtime.call_callable_value(mapper, [awaited, number_value(index)], this_arg)!
		} else {
			awaited
		}
		if runtime.throwing {
			return array_value([])
		}
		value := runtime.await_value(mapped)!
		if runtime.throwing {
			return array_value([])
		}
		out << value
	}
	return array_value(out)
}

fn (mut runtime Runtime) array_from_source_items(source Value) ![]Value {
	if is_typed_array_value(source) {
		return runtime.array_like_items(source)
	}
	if is_array_like_source(source) {
		iterator_method := object_property_lookup(source, property_key(symbol_iterator_value()))
		if !iterator_method.is_nullish() {
			if !is_callable(iterator_method) {
				runtime.throw_type_error('Array.from @@iterator method is not callable')
				return []
			}
			iterator := runtime.call_callable_value(iterator_method, [], source)!
			if runtime.throwing {
				return []
			}
			if iterator.kind != .object {
				runtime.throw_type_error('Array.from iterator must be an object')
				return []
			}
			return runtime.iterator_object_items(iterator)!
		}
	}
	items := runtime.iterable_items_value(source) or {
		if is_array_like_source(source) {
			return runtime.array_like_items(source)!
		}
		return err
	}
	return items
}

fn is_array_like_source(source Value) bool {
	return source.kind == .object || source.kind == .proxy || source.kind == .func
		|| source.kind == .native_func
}

fn array_like_items(source Value) []Value {
	length := array_like_length(source)
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << object_property_value(source, index.str())
	}
	return items
}

fn (mut runtime Runtime) array_like_items(source Value) ![]Value {
	if is_typed_array_value(source) {
		length := runtime.typed_array_current_length(source)
		runtime.guard_array_items(length, 'array-like materialization')!
		mut items := []Value{cap: length}
		for index in 0 .. length {
			items << runtime.typed_array_current_index_value(source, index)!
		}
		return items
	}
	length := array_like_length(source)
	runtime.guard_array_items(length, 'array-like materialization')!
	return array_like_items(source)
}

fn array_like_length(source Value) int {
	number := to_number(object_property_value(source, 'length'))
	if is_nan_number(number) || number <= 0 || !is_finite_number(number) {
		return 0
	}
	return int(math.trunc(number))
}

fn array_argument_list_items(source Value) ![]Value {
	if source.kind == .array {
		return source.items.clone()
	}
	if is_array_like_source(source) {
		return array_like_items(source)
	}
	return error('argumentsList must be array-like')
}
