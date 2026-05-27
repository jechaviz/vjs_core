module veloscript_core

import math

fn (mut runtime Runtime) array_from_values(values []Value) !Value {
	return runtime.array_from_values_with_constructor(values, undefined_value())
}

fn (mut runtime Runtime) array_from_values_with_constructor(values []Value, constructor Value) !Value {
	return runtime.array_from_values_with_constructor_and_ref(values, constructor, '')
}

fn (mut runtime Runtime) array_from_args(args []Expr, constructor Value) !Value {
	if args.len == 0 {
		return runtime.array_from_values_with_constructor_and_ref([], constructor, '')
	}
	source := runtime.eval_expr(args[0])!
	mut values := [source]
	if args.len > 1 {
		values << runtime.eval_argument_values(args[1..])!
	}
	source_ref := if args[0].kind == .identifier { args[0].value } else { '' }
	return runtime.array_from_values_with_constructor_and_ref(values, constructor, source_ref)
}

fn (mut runtime Runtime) array_from_values_with_constructor_and_ref(values []Value, constructor Value, source_ref string) !Value {
	if values.len == 0 {
		return runtime.array_from_constructed_result([], constructor, []Value{})!
	}
	uses_iterator := array_from_source_uses_iterator(values[0])
	has_mapper := values.len >= 2 && values[1].kind != .undefined
	mapper := if has_mapper { values[1] } else { undefined_value() }
	if has_mapper && !is_callable(mapper) {
		return error('Array.from mapper must be callable')
	}
	this_arg := if values.len > 2 { values[2] } else { undefined_value() }
	if uses_iterator && has_mapper && array_from_can_stream_iterator_source(values[0], source_ref) {
		items := runtime.array_from_mapped_iterator_items(values[0], source_ref, mapper, this_arg)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.guard_array_items(items.len, 'Array.from source')!
		return runtime.array_from_constructed_result(items, constructor, []Value{})!
	}
	items := runtime.array_from_source_items(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.guard_array_items(items.len, 'Array.from source')!
	if values.len < 2 || values[1].kind == .undefined {
		return runtime.array_from_constructed_result(items, constructor, array_from_constructor_args(uses_iterator,
			items.len))!
	}
	mut mapped := []Value{cap: items.len}
	for index, item in items {
		mapped << runtime.array_from_mapped_item(item, index, mapper, this_arg)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return runtime.array_from_constructed_result(mapped, constructor, array_from_constructor_args(uses_iterator,
		mapped.len))!
}

fn array_from_can_stream_iterator_source(source Value, source_ref string) bool {
	return (source.kind == .array && source_ref != '')
		|| source.kind in [.object, .proxy, .func, .native_func]
}

fn (mut runtime Runtime) array_from_mapped_iterator_items(source Value, source_ref string, mapper Value, this_arg Value) ![]Value {
	if source.kind == .array && source_ref != '' {
		return runtime.array_from_live_array_mapped_items(source, source_ref, mapper, this_arg)
	}
	iterator := runtime.array_from_iterator_object(source)!
	if runtime.throwing {
		return []
	}
	mut items := []Value{}
	mut index := 0
	for {
		value, done := runtime.array_from_iterator_next_value(iterator)!
		if runtime.throwing || done {
			return items
		}
		items << runtime.array_from_mapped_item(value, index, mapper, this_arg)!
		if runtime.throwing {
			return items
		}
		index++
	}
	return items
}

fn (mut runtime Runtime) array_from_live_array_mapped_items(source Value, source_ref string, mapper Value, this_arg Value) ![]Value {
	mut items := []Value{}
	mut index := 0
	for {
		current := runtime.lookup(source_ref) or { source }
		length := array_logical_length(current)
		if index >= length {
			return items
		}
		value := runtime.array_like_index_value(current, index)!
		if runtime.throwing {
			return items
		}
		items << runtime.array_from_mapped_item(value, index, mapper, this_arg)!
		if runtime.throwing {
			return items
		}
		index++
	}
	return items
}

fn (mut runtime Runtime) array_from_mapped_item(item Value, index int, mapper Value, this_arg Value) !Value {
	receiver := if is_runtime_global_object(this_arg) {
		runtime.global_this_value()
	} else {
		this_arg
	}
	return runtime.call_callable_value(mapper, [item, number_value(index)], receiver)
}

fn (mut runtime Runtime) array_from_iterator_object(source Value) !Value {
	iterator_method := runtime.object_get_property_value(source,
		property_key(symbol_iterator_value()))!
	if runtime.throwing {
		return undefined_value()
	}
	if !is_callable(iterator_method) {
		runtime.throw_type_error('Array.from iterator method is not callable')
		return undefined_value()
	}
	iterator := runtime.call_callable_value(iterator_method, [], source)!
	if runtime.throwing {
		return undefined_value()
	}
	if iterator.kind != .object {
		runtime.throw_type_error('Array.from iterator must be an object')
		return undefined_value()
	}
	return iterator
}

fn (mut runtime Runtime) array_from_iterator_next_value(iterator Value) !(Value, bool) {
	next := runtime.object_get_property_value(iterator, 'next')!
	if runtime.throwing {
		return undefined_value(), true
	}
	if !is_callable(next) {
		runtime.throw_type_error('Array.from iterator next method is not callable')
		return undefined_value(), true
	}
	result := runtime.call_callable_value(next, [], iterator)!
	if runtime.throwing {
		return undefined_value(), true
	}
	if result.kind != .object {
		runtime.throw_type_error('Array.from iterator next result is not an object')
		return undefined_value(), true
	}
	done := runtime.object_get_property_value(result, 'done')!
	if runtime.throwing || done.truthy() {
		return undefined_value(), true
	}
	value := runtime.object_get_property_value(result, 'value')!
	if runtime.throwing {
		return undefined_value(), true
	}
	return value, false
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
