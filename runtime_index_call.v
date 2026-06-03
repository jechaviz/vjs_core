module veloscript_core

fn (mut runtime Runtime) call_index_member(target Expr, args []Expr) !Value {
	return runtime.call_index_member_with_mode(target, args, false, false)
}

fn (mut runtime Runtime) call_index_member_optional_base(target Expr, args []Expr) !Value {
	return runtime.call_index_member_with_mode(target, args, true, false)
}

fn (mut runtime Runtime) call_index_member_optional(target Expr, args []Expr) !Value {
	return runtime.call_index_member_with_mode(target, args, target.kind == .optional_index, true)
}

fn (mut runtime Runtime) call_index_member_with_mode(target Expr, args []Expr, optional_base bool, optional_method bool) !Value {
	if target.args.len != 2 {
		return error('index call target missing')
	}
	base := runtime.eval_expr(target.args[0])!
	if base.is_nullish() && (optional_base || expr_contains_optional(target.args[0])) {
		return undefined_value()
	}
	key := runtime.eval_expr(target.args[1])!
	if base.kind == .array && is_symbol_iterator_key(key) {
		if is_typed_array_value(base) {
			return runtime.typed_array_values(base)!
		}
		source_ref := if target.args[0].kind == .identifier { target.args[0].value } else { '' }
		items := if is_typed_array_value(base) {
			runtime.typed_array_current_items(base)!
		} else {
			base.items
		}
		method := runtime.iterator_factory_value_with_ref(items, source_ref)
		return runtime.call_native_function_values_with_this(method,
			runtime.eval_argument_values(args)!, base)
	}
	if base.kind == .regexp && is_symbol_split_key(key) {
		return runtime.call_regexp_split(base, args, target.args[0])!
	}
	method := runtime.read_index(base, key)!
	if optional_method && method.is_nullish() {
		return undefined_value()
	}
	if method.kind == .func {
		return runtime.call_user_function(method, args, base, false)
	}
	if method.kind == .native_func {
		result, updated_this, updated := runtime.call_callable_value_with_this_update(method,
			runtime.eval_argument_values(args)!, base)!
		if updated && target.args[0].kind == .identifier {
			runtime.assign_name(target.args[0].value, updated_this)
		}
		return result
	}
	return runtime.throw_type_error('value is not callable')
}
