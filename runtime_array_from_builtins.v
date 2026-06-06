module veloscript_core

import math

struct ArrayFromIteratorStep {
	value    Value
	done     bool
	iterator Value
}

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
	if values.len == 0 || values[0].is_nullish() {
		return runtime.throw_type_error('Array.from items is not object coercible')
	}
	uses_iterator := runtime.array_from_source_uses_iterator(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	preconstructed := if uses_iterator {
		runtime.array_from_preconstruct_iterator_target(constructor)!
	} else {
		undefined_value()
	}
	if runtime.throwing {
		return undefined_value()
	}
	has_mapper := values.len >= 2 && values[1].kind != .undefined
	mapper := if has_mapper { values[1] } else { undefined_value() }
	if has_mapper && !is_callable(mapper) {
		return runtime.throw_type_error('Array.from mapper must be callable')
	}
	this_arg := if values.len > 2 { values[2] } else { undefined_value() }
	if uses_iterator && preconstructed.kind != .undefined {
		return runtime.array_from_constructed_iterator_result(values[0], source_ref,
			preconstructed, mapper, has_mapper, this_arg)
	}
	if uses_iterator && has_mapper && array_from_can_stream_iterator_source(values[0], source_ref) {
		items := runtime.array_from_mapped_iterator_items(values[0], source_ref, mapper, this_arg)!
		if runtime.throwing {
			return undefined_value()
		}
		runtime.guard_array_items(items.len, 'Array.from source')!
		return runtime.array_from_constructed_result_with_base(items, constructor, []Value{},
			preconstructed)!
	}
	items := runtime.array_from_source_items(values[0])!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.guard_array_items(items.len, 'Array.from source')!
	if values.len < 2 || values[1].kind == .undefined {
		return runtime.array_from_constructed_result_with_base(items, constructor, array_from_constructor_args(uses_iterator,
			items.len), preconstructed)!
	}
	mut mapped := []Value{cap: items.len}
	for index, item in items {
		mapped << runtime.array_from_mapped_item(item, index, mapper, this_arg)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return runtime.array_from_constructed_result_with_base(mapped, constructor, array_from_constructor_args(uses_iterator,
		mapped.len), preconstructed)!
}

fn (mut runtime Runtime) array_from_preconstruct_iterator_target(constructor Value) !Value {
	if !runtime.reflect_is_constructor_value(constructor)
		|| reflect_same_constructor(constructor, global_native_function('Array')) {
		return undefined_value()
	}
	if constructor.kind == .func {
		base := runtime.call_user_function_values(constructor, []Value{},
			runtime.constructor_this_value(constructor), true)!
		if runtime.throwing {
			return undefined_value()
		}
		return base
	}
	if constructor.kind == .native_func && constructor.text == 'Global.Object' {
		return object_value_with_hidden({}, {
			'constructor': constructor
		}, '')
	}
	return undefined_value()
}

fn (mut runtime Runtime) array_from_constructed_result_with_base(items []Value, constructor Value, constructor_args []Value, base Value) !Value {
	if base.kind != .undefined {
		return runtime.array_from_fill_constructed(base, items)
	}
	return runtime.array_from_constructed_result(items, constructor, constructor_args)
}

fn (mut runtime Runtime) array_from_constructed_iterator_result(source Value, source_ref string, base Value, mapper Value, has_mapper bool, this_arg Value) !Value {
	if source.kind == .array && source_ref != '' {
		return runtime.array_from_constructed_live_array_result(source, source_ref, base, mapper,
			has_mapper, this_arg)
	}
	iterator := runtime.array_from_iterator_object(source)!
	if runtime.throwing {
		return undefined_value()
	}
	mut result := base
	mut index := 0
	mut current_iterator := iterator
	for {
		step := runtime.array_from_iterator_next_value(current_iterator)!
		current_iterator = step.iterator
		if runtime.throwing {
			return undefined_value()
		}
		if step.done {
			return runtime.array_set_constructed_length_or_throw(result, index)
		}
		runtime.guard_array_next_item(index, 'Array.from iterator result')!
		mapped := if has_mapper {
			runtime.array_from_mapped_item(step.value, index, mapper, this_arg)!
		} else {
			step.value
		}
		if runtime.throwing {
			runtime.array_from_close_iterator_after_throw(current_iterator)!
			return undefined_value()
		}
		result = runtime.array_create_data_property_or_throw(result, index.str(), mapped)!
		if runtime.throwing {
			runtime.array_from_close_iterator_after_throw(current_iterator)!
			return undefined_value()
		}
		index++
	}
	return result
}

fn (mut runtime Runtime) array_from_constructed_live_array_result(source Value, source_ref string, base Value, mapper Value, has_mapper bool, this_arg Value) !Value {
	mut result := base
	mut index := 0
	for {
		current := runtime.lookup(source_ref) or { source }
		length := array_logical_length(current)
		if index >= length {
			return runtime.array_set_constructed_length_or_throw(result, index)
		}
		runtime.guard_array_next_item(index, 'Array.from live array result')!
		value := runtime.array_like_index_value(current, index)!
		if runtime.throwing {
			return undefined_value()
		}
		mapped := if has_mapper {
			runtime.array_from_mapped_item(value, index, mapper, this_arg)!
		} else {
			value
		}
		if runtime.throwing {
			return undefined_value()
		}
		result = runtime.array_create_data_property_or_throw(result, index.str(), mapped)!
		if runtime.throwing {
			return undefined_value()
		}
		index++
	}
	return result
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
	mut items := []Value{cap: runtime_array_source_initial_capacity(source)}
	mut index := 0
	mut current_iterator := iterator
	for {
		step := runtime.array_from_iterator_next_value(current_iterator)!
		current_iterator = step.iterator
		if runtime.throwing || step.done {
			return items
		}
		runtime.guard_array_next_item(items.len, 'Array.from iterator source')!
		items << runtime.array_from_mapped_item(step.value, index, mapper, this_arg)!
		if runtime.throwing {
			runtime.array_from_close_iterator_after_throw(current_iterator)!
			return items
		}
		index++
	}
	return items
}

fn (mut runtime Runtime) array_from_close_iterator_after_throw(iterator Value) ! {
	thrown := runtime.throw_value
	runtime.throwing = false
	runtime.throw_value = undefined_value()
	return_method := runtime.object_get_property_value(iterator, 'return')!
	if runtime.throwing {
		return
	}
	if is_callable(return_method) {
		runtime.call_callable_value_preserving_this_update(return_method, [], iterator)!
	}
	if !runtime.throwing {
		runtime.throwing = true
		runtime.throw_value = thrown
	}
}

fn (mut runtime Runtime) array_from_live_array_mapped_items(source Value, source_ref string, mapper Value, this_arg Value) ![]Value {
	mut items := []Value{cap: runtime_array_source_initial_capacity(source)}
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
		runtime.guard_array_next_item(items.len, 'Array.from live array source')!
		items << runtime.array_from_mapped_item(value, index, mapper, this_arg)!
		if runtime.throwing {
			return items
		}
		index++
	}
	return items
}

fn (mut runtime Runtime) array_from_mapped_item(item Value, index int, mapper Value, this_arg Value) !Value {
	return runtime.call_callable_value_preserving_this_update(mapper, [item, number_value(index)],
		this_arg)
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
	iterator := runtime.call_callable_value_preserving_this_update(iterator_method, [], source)!
	if runtime.throwing {
		return undefined_value()
	}
	if iterator.kind != .object {
		runtime.throw_type_error('Array.from iterator must be an object')
		return undefined_value()
	}
	return iterator
}

fn (mut runtime Runtime) array_from_iterator_next_value(iterator Value) !ArrayFromIteratorStep {
	next := runtime.object_get_property_value(iterator, 'next')!
	if runtime.throwing {
		return ArrayFromIteratorStep{
			done:     true
			iterator: iterator
		}
	}
	if !is_callable(next) {
		runtime.throw_type_error('Array.from iterator next method is not callable')
		return ArrayFromIteratorStep{
			done:     true
			iterator: iterator
		}
	}
	result, updated_iterator := runtime.call_callable_value_with_this_result(next, [], iterator)!
	if runtime.throwing {
		return ArrayFromIteratorStep{
			done:     true
			iterator: updated_iterator
		}
	}
	if result.kind != .object {
		runtime.throw_type_error('Array.from iterator next result is not an object')
		return ArrayFromIteratorStep{
			done:     true
			iterator: updated_iterator
		}
	}
	done := runtime.object_get_property_value(result, 'done')!
	if runtime.throwing || done.truthy() {
		return ArrayFromIteratorStep{
			done:     true
			iterator: updated_iterator
		}
	}
	value := runtime.object_get_property_value(result, 'value')!
	if runtime.throwing {
		return ArrayFromIteratorStep{
			done:     true
			iterator: updated_iterator
		}
	}
	return ArrayFromIteratorStep{
		value:    value
		iterator: updated_iterator
	}
}

fn array_from_constructor_args(uses_iterator bool, length int) []Value {
	if uses_iterator {
		return []Value{}
	}
	return [number_value(length)]
}

fn (mut runtime Runtime) array_from_source_uses_iterator(source Value) !bool {
	if is_array_like_source(source) || source.kind in [.boolean, .number, .bigint, .str, .symbol] {
		iterator_method := runtime.object_get_property_value(source,
			property_key(symbol_iterator_value()))!
		if runtime.throwing {
			return false
		}
		return !iterator_method.is_nullish()
	}
	return true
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
			iterator := runtime.call_callable_value_preserving_this_update(iterator_method, [],
				source)!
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

fn (mut runtime Runtime) array_argument_list_items(source Value) ![]Value {
	if !is_ecmascript_object_value(source) {
		runtime.throw_type_error('argumentsList must be an object')
		return []Value{}
	}
	length := runtime.array_like_length_value(source)!
	if runtime.throwing {
		return []Value{}
	}
	runtime.guard_array_items(length, 'argument list materialization')!
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << runtime.array_like_index_value(source, index)!
		if runtime.throwing {
			return []Value{}
		}
	}
	return items
}
