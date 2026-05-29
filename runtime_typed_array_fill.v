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
	mut result := base
	for index in from .. to {
		result = runtime.typed_array_set_current_index(result, index, value)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	runtime.assign_name(receiver, result)
	return result
}
