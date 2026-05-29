module veloscript_core

fn (mut runtime Runtime) typed_array_fill(target Expr, base Value, args []Expr) !Value {
	receiver := array_receiver_name(target, 'fill')!
	value := if args.len > 0 {
		typed_array_element(base.text, runtime.eval_expr(args[0])!)!
	} else {
		typed_array_element(base.text, undefined_value())!
	}
	if runtime.throwing {
		return undefined_value()
	}
	start_number := if args.len > 1 {
		runtime.to_number_value(runtime.eval_expr(args[1])!)!
	} else {
		0.0
	}
	if runtime.throwing {
		return undefined_value()
	}
	end_number := if args.len > 2 {
		runtime.to_number_value(runtime.eval_expr(args[2])!)!
	} else {
		f64(runtime.typed_array_current_length(base))
	}
	if runtime.throwing {
		return undefined_value()
	}
	start := int(start_number)
	end := int(end_number)
	from := clamp_index(start, runtime.typed_array_current_length(base))
	to := clamp_index(end, runtime.typed_array_current_length(base))
	mut items := base.items.clone()
	mut hidden := base.hidden.clone()
	for index in from .. to {
		if index < items.len {
			items[index] = value
		}
		hidden[typed_array_materialized_key(index)] = bool_value(true)
	}
	marked := value_with_own_properties(base, base.fields, hidden)
	mut result := array_value_preserve_metadata_with_length(marked, items,
		runtime.typed_array_current_length(base))
	buffer := runtime.typed_array_backing_buffer(base) or {
		runtime.assign_name(receiver, result)
		return result
	}
	result = runtime.typed_array_fill_backing_buffer(result, buffer, from, to, value)!
	runtime.assign_name(receiver, result)
	return result
}

fn (mut runtime Runtime) typed_array_fill_backing_buffer(view Value, buffer Value, from int, to int, value Value) !Value {
	if runtime.array_buffer_is_detached(buffer) {
		return runtime.throw_type_error('ArrayBuffer is detached')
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
