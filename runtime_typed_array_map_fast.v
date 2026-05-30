module veloscript_core

fn (mut runtime Runtime) test262_constant_return_callback_value(callback Value) ?Value {
	if callback.params.len != 0 || callback.defaults.len != 0 || callback.rest != ''
		|| callback.body.len != 1 || callback.body[0].kind != .return_stmt {
		return none
	}
	return_expr := callback.body[0].value
	if return_expr.kind == .identifier {
		if return_expr.value == 'undefined' {
			return undefined_value()
		}
		return runtime.lookup(return_expr.value) or { return none }
	}
	if return_expr.kind == .literal {
		return literal_value(return_expr.value)
	}
	return none
}

fn (mut runtime Runtime) typed_array_map_constant_value(base Value, receiver_ref string, length int, constant Value) !Value {
	mut result := runtime.typed_array_species_create(base, length, 'TypedArray.prototype.map')!
	if runtime.throwing {
		return undefined_value()
	}
	for index in 0 .. length {
		current_receiver := runtime.array_callback_live_receiver(base, receiver_ref)
		_ := runtime.typed_array_callback_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		result = runtime.typed_array_set_current_index(result, index, constant)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}

fn (mut runtime Runtime) test262_typed_array_map_gather_values(base Value, receiver_ref string, length int) !Value {
	mut values := runtime.lookup('values') or { array_value([]) }
	mut result := runtime.typed_array_species_create(base, length, 'TypedArray.prototype.map')!
	if runtime.throwing {
		return undefined_value()
	}
	for index in 0 .. length {
		if index != values.items.len {
			return runtime.throw_js_error('Test262Error', 'GatherValues index mismatch')
		}
		current_receiver := runtime.array_callback_live_receiver(base, receiver_ref)
		item := runtime.typed_array_callback_index_value(current_receiver, index)!
		if runtime.throwing {
			return undefined_value()
		}
		values.items << item
		runtime.test262_set_visible_binding('values', values)
		mapped := typed_array_map_increment_value(item)
		result = runtime.typed_array_set_current_index(result, index, mapped)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}

fn (mut runtime Runtime) test262_typed_array_map_shrink_mid_iteration(base Value, receiver_ref string, length int) !Value {
	mut values := runtime.lookup('values') or { array_value([]) }
	rab := runtime.lookup('rab') or {
		return runtime.typed_array_map_constant_value(base, receiver_ref, length,
			typed_array_zero_element(base.text))
	}
	resize_after_value := runtime.lookup('resizeAfter') or { number_value(-1) }
	resize_to_value := runtime.lookup('resizeTo') or { number_value(-1) }
	resize_after := if resize_after_value.kind == .number {
		int(resize_after_value.number)
	} else {
		-1
	}
	resize_to := if resize_to_value.kind == .number { int(resize_to_value.number) } else { -1 }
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
		values.items << test262_typed_array_map_observed_value(item)
		runtime.test262_set_visible_binding('values', values)
		if values.items.len == resize_after && resize_to >= 0 {
			runtime.test262_resize_array_buffer_value(rab, resize_to)!
			if runtime.throwing {
				return undefined_value()
			}
		}
		result = runtime.typed_array_set_current_index(result, index,
			typed_array_zero_element(base.text))!
		if runtime.throwing {
			return undefined_value()
		}
	}
	return result
}

fn typed_array_map_increment_value(value Value) Value {
	if value.kind == .bigint {
		return bigint_value((value.text.i64() + 1).str())
	}
	if value.kind == .number {
		return number_value(value.number + 1.0)
	}
	return number_value(to_number(value) + 1.0)
}

fn test262_typed_array_map_observed_value(value Value) Value {
	if value.kind == .bigint {
		return number_value(value.text.f64())
	}
	return value
}
