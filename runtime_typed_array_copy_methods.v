module veloscript_core

fn (mut runtime Runtime) typed_array_copy_within(target Expr, base Value, args []Expr) !Value {
	receiver := array_receiver_name(target, 'copyWithin')!
	length := base.items.len
	to := if args.len > 0 {
		clamp_index(int(to_number(runtime.eval_expr(args[0])!)), length)
	} else {
		0
	}
	from := if args.len > 1 {
		clamp_index(int(to_number(runtime.eval_expr(args[1])!)), length)
	} else {
		0
	}
	final := if args.len > 2 {
		clamp_index(int(to_number(runtime.eval_expr(args[2])!)), length)
	} else {
		length
	}
	count := min_int(final - from, length - to)
	mut items := base.items.clone()
	if count > 0 {
		snapshot := items[from..from + count].clone()
		for offset, item in snapshot {
			items[to + offset] = item
		}
	}
	result := typed_array_value(base.text, items)
	runtime.assign_name(receiver, result)
	return result
}

fn (mut runtime Runtime) typed_array_copy_within_values(base Value, values []Value) !Value {
	length := runtime.typed_array_current_length(base)
	to := if values.len > 0 {
		clamp_index(int(to_number(values[0])), length)
	} else {
		0
	}
	from := if values.len > 1 {
		clamp_index(int(to_number(values[1])), length)
	} else {
		0
	}
	final := if values.len > 2 {
		clamp_index(int(to_number(values[2])), length)
	} else {
		length
	}
	count := min_int(final - from, length - to)
	if count <= 0 || from == to {
		return base
	}
	mut items := []Value{cap: length}
	for index in 0 .. length {
		items << runtime.typed_array_current_index_value(base, index)!
	}
	snapshot := items[from..from + count].clone()
	for offset, item in snapshot {
		items[to + offset] = typed_array_element(base.text, item)!
	}
	updated := array_value_preserve_metadata_with_length(base, items, length)
	runtime.sync_typed_array_buffer_ref(updated)!
	runtime.sync_typed_array_buffer_value(updated)!
	return updated
}

fn (mut runtime Runtime) assign_typed_array_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}
