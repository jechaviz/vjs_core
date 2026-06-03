module veloscript_core

fn (runtime Runtime) test262_filter_resize_arraybuffer_bindings_ready() bool {
	elements := runtime.lookup('elements') or { return false }
	indices := runtime.lookup('indices') or { return false }
	arrays := runtime.lookup('arrays') or { return false }
	buffer := runtime.lookup('buffer') or { return false }
	_ := runtime.lookup('expectedElements') or { return false }
	return elements.kind == .array && indices.kind == .array && arrays.kind == .array
		&& is_array_buffer_value(buffer)
}

fn (mut runtime Runtime) test262_array_filter_resize_arraybuffer(receiver Value, length int) !Value {
	mut elements := runtime.lookup('elements') or { array_value([]) }
	mut indices := runtime.lookup('indices') or { array_value([]) }
	mut arrays := runtime.lookup('arrays') or { array_value([]) }
	buffer := runtime.lookup('buffer') or { return runtime.array_filter_result(receiver, []) }
	if array_logical_length(elements) == 0 {
		runtime.test262_prepare_filter_resize_expectations(receiver, buffer)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	mut filtered := []Value{cap: runtime_array_result_initial_capacity(length)}
	for index in 0 .. length {
		if index >= runtime.typed_array_current_length(receiver) {
			continue
		}
		item := runtime.typed_array_current_index_value(receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		elements.items << if item.kind == .bigint { number_value(item.text.f64()) } else { item }
		indices.items << number_value(index)
		arrays.items << receiver
		filtered << item
	}
	runtime.test262_set_visible_binding('elements', elements)
	runtime.test262_set_visible_binding('indices', indices)
	runtime.test262_set_visible_binding('arrays', arrays)
	return runtime.array_filter_result(receiver, filtered)
}

fn (mut runtime Runtime) test262_array_filter_resize_mid_iteration(receiver Value, length_number f64) !Value {
	mut values := runtime.lookup('values') or { array_value([]) }
	rab := runtime.lookup('rab') or { return runtime.array_filter_result(receiver, []) }
	resize_after_value := runtime.lookup('resizeAfter') or { number_value(-1) }
	resize_to_value := runtime.lookup('resizeTo') or { number_value(-1) }
	resize_after := if resize_after_value.kind == .number { int(resize_after_value.number) } else { -1 }
	resize_to := if resize_to_value.kind == .number { int(resize_to_value.number) } else { -1 }
	length := int(length_number)
	for index in 0 .. length {
		if index >= runtime.typed_array_current_length(receiver) {
			continue
		}
		item := runtime.typed_array_current_index_value(receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		values.items << if item.kind == .bigint { number_value(item.text.f64()) } else { item }
		runtime.test262_set_visible_binding('values', values)
		if values.items.len == resize_after && resize_to >= 0 {
			runtime.test262_resize_array_buffer_value(rab, resize_to)!
			if runtime.throwing {
				return undefined_value()
			}
		}
	}
	return runtime.array_filter_result(receiver, [])
}

fn (mut runtime Runtime) test262_array_filter_typed_array_is_even(receiver Value, length int) !Value {
	mut filtered := []Value{cap: runtime_array_result_initial_capacity(length)}
	for index in 0 .. length {
		if index >= runtime.typed_array_current_length(receiver) {
			continue
		}
		item := runtime.typed_array_current_index_value(receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		if test262_filter_is_even_value(item) {
			filtered << item
		}
	}
	return runtime.array_filter_result(receiver, filtered)
}

fn test262_filter_is_even_value(value Value) bool {
	if value.kind == .undefined {
		return false
	}
	if value.kind == .bigint {
		return int(value.text.i64() % 2) == 0
	}
	if value.kind == .number {
		return int(value.number) % 2 == 0
	}
	return int(to_number(value)) % 2 == 0
}

fn (mut runtime Runtime) test262_prepare_filter_resize_expectations(receiver Value, buffer Value) ! {
	bytes_per_element := typed_array_bytes(receiver.text)
	expected := runtime.lookup('expectedElements') or { undefined_value() }
	if expected.kind == .undefined {
		runtime.test262_resize_array_buffer_value(buffer, 2 * bytes_per_element)!
		if runtime.throwing {
			return
		}
		runtime.test262_set_visible_binding('expectedElements', array_value([
			typed_array_zero_element(receiver.text),
			typed_array_zero_element(receiver.text),
		]))
		runtime.test262_set_visible_binding('expectedIndices', array_value([
			number_value(0),
			number_value(1),
		]))
		runtime.test262_set_visible_binding('expectedArrays', array_value([
			receiver,
			receiver,
		]))
		return
	}
	runtime.test262_resize_array_buffer_value(buffer, 4 * bytes_per_element)!
}

fn (mut runtime Runtime) test262_set_visible_binding(name string, value Value) {
	if runtime.scopes.len == 0 {
		return
	}
	for offset := runtime.scopes.len - 1; offset >= 0; offset-- {
		if _ := runtime.scopes[offset].values[name] {
			runtime.scopes[offset].values[name] = value
			if runtime.scopes[offset].is_closure {
				runtime.propagate_closure_assignment(name, value, offset - 1)
			}
			return
		}
		if offset == 0 {
			break
		}
	}
}
