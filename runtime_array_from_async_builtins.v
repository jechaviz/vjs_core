module veloscript_core

fn (mut runtime Runtime) array_from_async_values(values []Value) !Value {
	return runtime.array_from_async_values_with_constructor(values, undefined_value())
}

fn (mut runtime Runtime) array_from_async_values_with_constructor(values []Value, constructor Value) !Value {
	slot := runtime.add_pending_promise_slot()
	result := runtime.array_from_async_collect(values, constructor) or {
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

fn (mut runtime Runtime) array_from_async_collect(values []Value, constructor Value) !Value {
	if values.len == 0 {
		return runtime.array_from_constructed_result([], constructor, [
			number_value(0),
		])
	}
	has_mapper := values.len > 1 && values[1].kind != .undefined
	mapper := if has_mapper { values[1] } else { undefined_value() }
	if has_mapper && !is_callable(mapper) {
		return error('Array.fromAsync mapper must be callable')
	}
	this_arg := if values.len > 2 { values[2] } else { undefined_value() }
	uses_iterator := runtime.array_from_source_uses_iterator(values[0])!
	if runtime.throwing {
		return array_value([])
	}
	if uses_iterator && runtime.reflect_is_constructor_value(constructor)
		&& !reflect_same_constructor(constructor, global_native_function('Array')) {
		base := runtime.array_from_preconstruct_iterator_target(constructor)!
		if runtime.throwing {
			return array_value([])
		}
		if base.kind != .undefined {
			return runtime.array_from_async_constructed_iterator_collect(values[0], base, mapper,
				has_mapper, this_arg)
		}
	}
	if has_mapper && uses_iterator && array_from_can_stream_iterator_source(values[0], '') {
		return runtime.array_from_async_iterator_collect(values[0], mapper, this_arg)
	}
	items := runtime.array_from_source_items(values[0])!
	if runtime.throwing {
		return array_value([])
	}
	runtime.guard_array_items(items.len, 'Array.fromAsync source')!
	mut out := []Value{cap: items.len}
	for index, item in items {
		awaited := runtime.await_value(item)!
		if runtime.throwing {
			return array_value([])
		}
		mapped := if has_mapper {
			runtime.call_callable_value_preserving_this_update(mapper, [
				awaited,
				number_value(index),
			], this_arg)!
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
	return runtime.array_from_constructed_result(out, constructor, array_from_constructor_args(uses_iterator,
		out.len))
}

fn (mut runtime Runtime) array_from_async_iterator_collect(source Value, mapper Value, this_arg Value) !Value {
	iterator := runtime.array_from_iterator_object(source)!
	if runtime.throwing {
		return array_value([])
	}
	mut current_iterator := iterator
	mut out := []Value{cap: runtime_array_source_initial_capacity(source)}
	mut index := 0
	for {
		step := runtime.array_from_iterator_next_value(current_iterator)!
		current_iterator = step.iterator
		if runtime.throwing {
			return array_value([])
		}
		if step.done {
			return array_value(out)
		}
		awaited := runtime.await_value(step.value)!
		if runtime.throwing {
			runtime.array_from_close_iterator_after_throw(current_iterator)!
			return array_value([])
		}
		mapped := runtime.call_callable_value_preserving_this_update(mapper, [
			awaited,
			number_value(index),
		], this_arg)!
		if runtime.throwing {
			runtime.array_from_close_iterator_after_throw(current_iterator)!
			return array_value([])
		}
		value := runtime.await_value(mapped)!
		if runtime.throwing {
			runtime.array_from_close_iterator_after_throw(current_iterator)!
			return array_value([])
		}
		runtime.guard_array_next_item(out.len, 'Array.fromAsync iterator source')!
		out << value
		index++
	}
	return array_value(out)
}

fn (mut runtime Runtime) array_from_async_constructed_iterator_collect(source Value, base Value, mapper Value, has_mapper bool, this_arg Value) !Value {
	iterator := runtime.array_from_iterator_object(source)!
	if runtime.throwing {
		return array_value([])
	}
	mut current_iterator := iterator
	mut result := base
	mut index := 0
	for {
		step := runtime.array_from_iterator_next_value(current_iterator)!
		current_iterator = step.iterator
		if runtime.throwing {
			return array_value([])
		}
		if step.done {
			return runtime.array_set_constructed_length_or_throw(result, index)
		}
		awaited := runtime.await_value(step.value)!
		if runtime.throwing {
			runtime.array_from_close_iterator_after_throw(current_iterator)!
			return array_value([])
		}
		value := if has_mapper {
			mapped := runtime.call_callable_value_preserving_this_update(mapper, [
				awaited,
				number_value(index),
			], this_arg)!
			if runtime.throwing {
				runtime.array_from_close_iterator_after_throw(current_iterator)!
				return array_value([])
			}
			resolved := runtime.await_value(mapped)!
			if runtime.throwing {
				runtime.array_from_close_iterator_after_throw(current_iterator)!
				return array_value([])
			}
			resolved
		} else {
			awaited
		}
		runtime.guard_array_next_item(index, 'Array.fromAsync iterator result')!
		result = runtime.array_create_data_property_or_throw(result, index.str(), value)!
		if runtime.throwing {
			runtime.array_from_close_iterator_after_throw(current_iterator)!
			return array_value([])
		}
		index++
	}
	return result
}
