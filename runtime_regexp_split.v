module veloscript_core

fn (mut runtime Runtime) call_regexp_split(base Value, args []Expr, receiver Expr) !Value {
	text := if args.len > 0 { runtime.eval_expr(args[0])!.display() } else { 'undefined' }
	mut splitter := base
	if stored_own_property_exists(base, property_key(symbol_match_value())) {
		runtime.object_get_property_value(base, property_key(symbol_match_value()))!
		if runtime.throwing {
			return undefined_value()
		}
		if receiver.kind == .identifier {
			current := runtime.lookup(receiver.value)!
			if current.kind == .regexp {
				splitter = current
			}
		}
	}
	separator := splitter.text
	limit := if args.len > 1 {
		runtime.regexp_split_limit(args[1])!
	} else {
		-1
	}
	if runtime.throwing {
		return undefined_value()
	}
	if limit == 0 {
		return array_value([])
	}
	return array_value(split_string_parts(text, separator, limit).map(string_value(it)))
}

fn (mut runtime Runtime) regexp_split_limit(expr Expr) !int {
	value := runtime.eval_expr(expr)!
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0
	}
	if is_nan_number(number) || number == 0 {
		return 0
	}
	if !is_finite_number(number) || number < 0 {
		return -1
	}
	return int(number)
}
