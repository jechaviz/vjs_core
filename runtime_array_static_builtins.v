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
	if base.kind == .array && items.len == 0 {
		return base
	}
	if !base.extensible && items.len > 0 {
		return runtime.throw_type_error('Array species result is not extensible')
	}
	for index in 0 .. items.len {
		property := own_property(base, index.str())
		if property.exists && !property.configurable {
			return runtime.throw_type_error('Array species result blocks created properties')
		}
	}
	if base.kind == .array {
		return array_value_preserve_metadata(base, items)
	}
	mut fields := base.fields.clone()
	for index, item in items {
		fields[index.str()] = item
	}
	fields['length'] = number_value(items.len)
	return value_with_own_properties(base, fields, base.hidden)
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
