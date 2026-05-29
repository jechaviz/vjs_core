module veloscript_core

fn (mut runtime Runtime) typed_array_copy_within(target Expr, base Value, args []Expr) !Value {
	runtime.typed_array_validate_write_target(base, 'TypedArray.prototype.copyWithin')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	detach_epoch := runtime.array_buffer_detach_epoch
	watch_detach_epoch := !runtime.typed_array_has_backing_buffer(base)
	values := runtime.eval_typed_array_copy_within_args(args)!
	if runtime.throwing {
		return undefined_value()
	}
	live_base := runtime.typed_array_live_receiver(target, base)
	result := runtime.typed_array_copy_within_validated(live_base, length, values, detach_epoch,
		watch_detach_epoch)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.assign_typed_array_receiver(target, result)
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = result
	return result
}

fn (mut runtime Runtime) typed_array_copy_within_values(base Value, values []Value) !Value {
	runtime.typed_array_validate_write_target(base, 'TypedArray.prototype.copyWithin')!
	if runtime.throwing {
		return undefined_value()
	}
	length := runtime.typed_array_current_length(base)
	detach_epoch := runtime.array_buffer_detach_epoch
	watch_detach_epoch := !runtime.typed_array_has_backing_buffer(base)
	result := runtime.typed_array_copy_within_validated(base, length, values, detach_epoch,
		watch_detach_epoch)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.last_call_this_updated = true
	runtime.last_call_this_value = result
	return result
}

fn (mut runtime Runtime) array_copy_within_typed_array_values(base Value, values []Value) !Value {
	length := runtime.typed_array_current_length(base)
	target_number := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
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
	to := clamp_array_copy_index(target_number, length)
	from := clamp_array_copy_index(start_number, length)
	final := clamp_array_copy_index(end_number, length)
	count := min_int(final - from, length - to)
	return runtime.typed_array_copy_within_range(base, from, to, count)
}

fn (mut runtime Runtime) eval_typed_array_copy_within_args(args []Expr) ![]Value {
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

fn (mut runtime Runtime) typed_array_copy_within_validated(base Value, length int, values []Value, detach_epoch int, watch_detach_epoch bool) !Value {
	target_number := if values.len > 0 { runtime.to_number_value(values[0])! } else { 0.0 }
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
	to := clamp_array_copy_index(target_number, length)
	from := clamp_array_copy_index(start_number, length)
	final := clamp_array_copy_index(end_number, length)
	count := min_int(final - from, length - to)
	if watch_detach_epoch && runtime.array_buffer_detach_epoch > detach_epoch {
		return runtime.throw_type_error('ArrayBuffer is detached')
	}
	runtime.typed_array_validate_write_buffer_state(base, 'TypedArray.prototype.copyWithin')!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.typed_array_copy_within_range(base, from, to, count)
}

fn (mut runtime Runtime) typed_array_copy_within_range(base Value, from int, to int, count int) !Value {
	current_length := runtime.typed_array_current_length(base)
	mut items := []Value{cap: current_length}
	for index in 0 .. current_length {
		items << runtime.typed_array_current_index_value(base, index)!
	}
	if count <= 0 {
		return runtime.typed_array_update_items_result(base, items)
	}
	mut snapshot := []Value{cap: count}
	mut present := []bool{cap: count}
	for offset in 0 .. count {
		source := from + offset
		if source >= 0 && source < current_length {
			snapshot << items[source]
			present << true
		} else {
			snapshot << undefined_value()
			present << false
		}
	}
	mut hidden := base.hidden.clone()
	for offset, item in snapshot {
		if !present[offset] {
			continue
		}
		target := to + offset
		if target < 0 || target >= current_length {
			continue
		}
		items[target] = item
		hidden[typed_array_materialized_key(target)] = bool_value(true)
	}
	marked := value_with_own_properties(base, base.fields, hidden)
	return runtime.typed_array_update_items_result(marked, items)
}

fn (mut runtime Runtime) typed_array_update_items_result(base Value, items []Value) !Value {
	result := array_value_preserve_metadata_with_length(base, items, items.len)
	buffer := runtime.typed_array_backing_buffer(base) or { return result }
	updated_buffer := typed_array_write_items_to_buffer(result, buffer)
	preserved := runtime.array_buffer_value_preserve_identity(buffer, updated_buffer)
	if ref := typed_array_buffer_ref_name(base) {
		runtime.assign_name(ref, preserved)
	}
	if typed_array_buffer_value_key !in result.hidden {
		return result
	}
	mut hidden := result.hidden.clone()
	hidden[typed_array_buffer_value_key] = preserved
	return value_with_own_properties(result, result.fields, hidden)
}

fn (mut runtime Runtime) assign_typed_array_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}
