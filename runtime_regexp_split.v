module veloscript_core

fn (mut runtime Runtime) call_regexp_split(base Value, args []Expr, receiver Expr) !Value {
	text_value := if args.len > 0 { runtime.eval_expr(args[0])! } else { undefined_value() }
	text := runtime.to_js_string_value(text_value)!
	if runtime.throwing {
		return undefined_value()
	}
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
		runtime.split_limit(runtime.eval_expr(args[1])!)!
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
