module veloscript_core

fn (mut runtime Runtime) call_number_static(name string, args []Expr) !Value {
	if args_match_plain_arity(args, 1) && number_plain_predicate_name(name) {
		value := runtime.eval_expr(args[0])!
		match name {
			'isNaN' {
				return bool_value(value.kind == .number && is_nan_number(value.number))
			}
			'isFinite' {
				return bool_value(value.kind == .number && is_finite_number(value.number))
			}
			'isInteger' {
				return bool_value(value.kind == .number && is_integer_number(value.number))
			}
			'isSafeInteger' {
				return bool_value(value.kind == .number && is_safe_integer_number(value.number))
			}
			else {}
		}
	}
	return runtime.call_number_static_values(name, runtime.eval_argument_values(args)!)
}

fn number_plain_predicate_name(name string) bool {
	return match name {
		'isNaN', 'isFinite', 'isInteger', 'isSafeInteger' { true }
		else { false }
	}
}

fn (mut runtime Runtime) call_number_static_values(name string, values []Value) !Value {
	value := if values.len > 0 { values[0] } else { undefined_value() }
	return match name {
		'isNaN' {
			bool_value(value.kind == .number && is_nan_number(value.number))
		}
		'isFinite' {
			bool_value(value.kind == .number && is_finite_number(value.number))
		}
		'isInteger' {
			bool_value(value.kind == .number && is_integer_number(value.number))
		}
		'isSafeInteger' {
			bool_value(value.kind == .number && is_safe_integer_number(value.number))
		}
		'parseInt' {
			text := runtime.to_js_string_value(value)!
			if runtime.throwing {
				return undefined_value()
			}
			radix := runtime.parse_int_radix_argument(values)!
			if runtime.throwing {
				return undefined_value()
			}
			number_value(parse_int_value(text, radix))
		}
		'parseFloat' {
			text := runtime.to_js_string_value(value)!
			if runtime.throwing {
				return undefined_value()
			}
			number_value(parse_float_value(text))
		}
		else {
			error('unsupported Number.${name}')
		}
	}
}
