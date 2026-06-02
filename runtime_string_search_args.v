module veloscript_core

fn (mut runtime Runtime) string_expr_search_arg(args []Expr, index int, method string) !string {
	value := if args.len > index { runtime.eval_expr(args[index])! } else { undefined_value() }
	runtime.reject_string_regexp_search_value(value, method)!
	if runtime.throwing {
		return ''
	}
	return runtime.to_js_string_value(value)
}

fn (mut runtime Runtime) string_expr_arg(args []Expr, index int, default_value string) !string {
	if args.len <= index {
		return default_value
	}
	value := runtime.eval_expr(args[index])!
	return runtime.to_js_string_value(value)
}

fn (mut runtime Runtime) string_value_search_arg(values []Value, index int, method string) !string {
	value := if values.len > index { values[index] } else { undefined_value() }
	runtime.reject_string_regexp_search_value(value, method)!
	if runtime.throwing {
		return ''
	}
	return runtime.to_js_string_value(value)
}

fn (mut runtime Runtime) reject_string_regexp_search_value(value Value, method string) ! {
	if runtime.is_regexp_search_value(value)! {
		runtime.throw_type_error('String.prototype.${method} search value must not be RegExp')
	}
}

fn (mut runtime Runtime) is_regexp_search_value(value Value) !bool {
	if value.is_nullish() {
		return false
	}
	if string_search_value_may_have_symbol_match(value) {
		matcher := runtime.object_get_property_value(value, property_key(symbol_match_value()))!
		if runtime.throwing {
			return false
		}
		if matcher.kind != .undefined {
			return matcher.truthy()
		}
	}
	return value.kind == .regexp
}

fn string_search_value_may_have_symbol_match(value Value) bool {
	return value.kind in [.object, .array, .func, .native_func, .regexp, .date, .proxy]
}
