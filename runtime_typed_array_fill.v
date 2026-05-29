module veloscript_core

fn (mut runtime Runtime) typed_array_fill(target Expr, base Value, args []Expr) !Value {
	runtime.typed_array_validate_write_target(base, 'TypedArray.prototype.fill')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	detach_epoch := runtime.array_buffer_detach_epoch
	watch_detach_epoch := !runtime.typed_array_has_backing_buffer(base)
	values := runtime.eval_typed_array_fill_args(args)!
	if runtime.throwing {
		return undefined_value()
	}
	live_base := runtime.typed_array_live_receiver(target, base)
	result := runtime.typed_array_fill_validated(live_base, length, values, detach_epoch,
		watch_detach_epoch)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.assign_typed_array_receiver(target, result)
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = result
	return result
}

fn (runtime Runtime) typed_array_live_receiver(target Expr, base Value) Value {
	if target.args.len == 0 || target.args[0].kind != .identifier {
		return base
	}
	current := runtime.lookup(target.args[0].value) or { return base }
	if is_typed_array_value(current) && current.text == base.text {
		return current
	}
	return base
}

fn (mut runtime Runtime) typed_array_fill_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_write_target(base, 'TypedArray.prototype.fill')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	detach_epoch := runtime.array_buffer_detach_epoch
	watch_detach_epoch := !runtime.typed_array_has_backing_buffer(base)
	result := runtime.typed_array_fill_validated(base, length, values, detach_epoch,
		watch_detach_epoch)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = result
	return result
}

fn (mut runtime Runtime) eval_typed_array_fill_args(args []Expr) ![]Value {
	mut values := []Value{cap: 3}
	limit := if args.len < 3 { args.len } else { 3 }
	for index in 0 .. limit {
		values << runtime.eval_expr(args[index])!
		if runtime.throwing {
			return values
		}
	}
	return values
}

fn (mut runtime Runtime) typed_array_fill_validated(base Value, length int, values []Value, detach_epoch int, watch_detach_epoch bool) !Value {
	value_arg := if values.len > 0 { values[0] } else { undefined_value() }
	value := runtime.typed_array_coerce_element(base.text, value_arg)!
	if runtime.throwing {
		return undefined_value()
	}
	start_number := if values.len > 1 { runtime.to_number_value(values[1])! } else { 0.0 }
	if runtime.throwing {
		return undefined_value()
	}
	end_number := if values.len > 2 && values[2].kind != .undefined {
		runtime.to_number_value(values[2])!
	} else {
		f64(length)
	}
	if runtime.throwing {
		return undefined_value()
	}
	from := int(clamp_array_fill_index(start_number, f64(length)))
	to := int(clamp_array_fill_index(end_number, f64(length)))
	if watch_detach_epoch && runtime.array_buffer_detach_epoch > detach_epoch {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	runtime.typed_array_validate_write_buffer_state(base, 'TypedArray.prototype.fill')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_fill_range(base, value, from, to)
}

fn (runtime Runtime) typed_array_has_backing_buffer(base Value) bool {
	if _ := runtime.typed_array_backing_buffer(base) {
		return true
	}
	return false
}

fn (mut runtime Runtime) typed_array_validate_write_target(base Value, method string) ! {
	if !is_typed_array_value(base) {
		runtime.throw_type_error('${method} receiver is not a TypedArray')
		return
	}
	runtime.typed_array_validate_write_buffer_state(base, method)!
}

fn (mut runtime Runtime) typed_array_validate_read_target(base Value, method string) ! {
	if !is_typed_array_value(base) {
		runtime.throw_type_error('${method} receiver is not a TypedArray')
		return
	}
	if buffer := runtime.typed_array_backing_buffer(base) {
		if runtime.array_buffer_is_detached(buffer) {
			runtime.throw_type_error('ArrayBuffer is detached')
			return
		}
	}
	if runtime.typed_array_view_out_of_bounds(base) {
		runtime.throw_type_error('${method} receiver is out of bounds')
		return
	}
}

fn (mut runtime Runtime) typed_array_validate_write_buffer_state(base Value, method string) ! {
	if buffer := runtime.typed_array_backing_buffer(base) {
		if runtime.array_buffer_is_detached(buffer) {
			runtime.throw_type_error('ArrayBuffer is detached')
			return
		}
		if array_buffer_immutable(buffer) {
			runtime.throw_type_error('ArrayBuffer is immutable')
			return
		}
	}
	if runtime.typed_array_view_out_of_bounds(base) {
		runtime.throw_type_error('${method} receiver is out of bounds')
		return
	}
}

fn (mut runtime Runtime) typed_array_fill_range(base Value, value Value, from int, to int) !Value {
	length := runtime.typed_array_current_length(base)
	mut items := base.items.clone()
	mut hidden := base.hidden.clone()
	for index in from .. to {
		if index < items.len {
			items[index] = value
		}
		hidden[typed_array_materialized_key(index)] = bool_value(true)
	}
	marked := value_with_own_properties(base, base.fields, hidden)
	mut result := array_value_preserve_metadata_with_length(marked, items, length)
	buffer := runtime.typed_array_backing_buffer(base) or { return result }
	result = runtime.typed_array_fill_backing_buffer(result, buffer, from, to, value)!
	return result
}

fn (mut runtime Runtime) typed_array_fill_backing_buffer(view Value, buffer Value, from int, to int, value Value) !Value {
	if runtime.array_buffer_is_detached(buffer) {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	if array_buffer_immutable(buffer) {
		return runtime.throw_type_error('ArrayBuffer is immutable')
	}
	if runtime.typed_array_view_out_of_bounds(view) {
		return runtime.throw_type_error('TypedArray view is out of bounds')
	}
	byte_offset := typed_array_byte_offset_value(view)
	bytes_per_element := typed_array_bytes(view.text)
	mut bytes := buffer.items.clone()
	mut buffer_hidden := buffer.hidden.clone()
	for index in from .. to {
		byte_index := byte_offset + index * bytes_per_element
		if byte_index < 0 || byte_index >= bytes.len {
			continue
		}
		bytes[byte_index] = typed_array_low_byte(value)
		buffer_hidden[typed_array_buffer_materialized_key(view.text, byte_index)] = value
	}
	mut materialized_buffer := array_buffer_value_preserve_metadata(buffer, bytes)
	materialized_buffer = value_with_own_properties(materialized_buffer,
		materialized_buffer.fields, buffer_hidden)
	updated_buffer := runtime.array_buffer_value_preserve_identity(buffer, materialized_buffer)
	if ref := typed_array_buffer_ref_name(view) {
		runtime.assign_name(ref, updated_buffer)
	}
	if typed_array_buffer_value_key !in view.hidden {
		return view
	}
	mut view_hidden := view.hidden.clone()
	view_hidden[typed_array_buffer_value_key] = updated_buffer
	return value_with_own_properties(view, view.fields, view_hidden)
}
