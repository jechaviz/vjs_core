module veloscript_core

fn (mut runtime Runtime) array_buffer_transfer(target Expr, base Value, args []Expr) !Value {
	if runtime.array_buffer_is_detached(base) {
		return error('ArrayBuffer is detached')
	}
	new_length := if args.len > 0 {
		value := runtime.eval_expr(args[0])!
		if value.kind == .undefined {
			base.items.len
		} else {
			int(to_number(value))
		}
	} else {
		base.items.len
	}
	if new_length < 0 {
		return error('ArrayBuffer transfer length must be non-negative')
	}
	resizable := target.value == 'transfer' && array_buffer_resizable(base)
	max_length := if resizable { array_buffer_max_length(base) } else { new_length }
	if new_length > max_length {
		return error('ArrayBuffer resize length out of range')
	}
	mut bytes := []Value{cap: new_length}
	limit := if new_length < base.items.len { new_length } else { base.items.len }
	bytes << base.items[..limit]
	for _ in limit .. new_length {
		bytes << number_value(0)
	}
	runtime.assign_array_buffer_receiver(target, array_buffer_detached_value())
	return runtime.array_buffer_value_with_identity(array_buffer_value_with_capacity(bytes,
		max_length, resizable))
}

fn (mut runtime Runtime) array_buffer_resize(target Expr, base Value, args []Expr) !Value {
	if runtime.array_buffer_is_detached(base) {
		return error('ArrayBuffer is detached')
	}
	if !array_buffer_resizable(base) {
		return error('ArrayBuffer is not resizable')
	}
	new_length := if args.len > 0 { int(to_number(runtime.eval_expr(args[0])!)) } else { 0 }
	max_length := array_buffer_max_length(base)
	if new_length < 0 || new_length > max_length {
		return error('ArrayBuffer resize length out of range')
	}
	mut bytes := []Value{cap: new_length}
	limit := if new_length < base.items.len { new_length } else { base.items.len }
	bytes << base.items[..limit]
	for _ in limit .. new_length {
		bytes << number_value(0)
	}
	runtime.assign_array_buffer_receiver(target, array_buffer_value_with_capacity(bytes,
		max_length, true))
	return undefined_value()
}

fn array_buffer_resizable(base Value) bool {
	return object_property_lookup(base, 'resizable').truthy()
}

fn array_buffer_max_length(base Value) int {
	value := object_property_lookup(base, 'maxByteLength')
	if value.kind == .number {
		return int(value.number)
	}
	return base.items.len
}

fn (mut runtime Runtime) assign_array_buffer_receiver(target Expr, value Value) {
	if target.args.len > 0 && target.args[0].kind == .identifier {
		runtime.assign_name(target.args[0].value, value)
	}
}
