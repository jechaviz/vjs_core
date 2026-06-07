module veloscript_core

fn (mut runtime Runtime) call_primitive_value_member(target Expr, base Value, args []Expr, optional_method bool) !Value {
	method := runtime.current_primitive_prototype_property_value(base, target.value)!
	if runtime.throwing {
		return undefined_value()
	}
	if method.kind != .undefined || runtime.primitive_prototype_has_property(base, target.value) {
		if optional_method && method.is_nullish() {
			return undefined_value()
		}
		if method.kind == .func {
			return runtime.call_user_function_values_raw_this(method,
				runtime.eval_argument_values(args)!, base)!
		}
		if method.kind == .native_func {
			return runtime.call_native_function_values_with_this(method,
				runtime.eval_argument_values(args)!, base)
		}
		return runtime.throw_type_error('${target.value} is not callable')
	}
	return runtime.call_primitive_builtin_member(target.value, base, args)
}

fn (mut runtime Runtime) call_primitive_builtin_member(name string, base Value, args []Expr) !Value {
	return match base.kind {
		.str { runtime.call_string_member(name, base, args)! }
		.number { runtime.call_number_member(name, base, args)! }
		.bigint { runtime.call_bigint_member(name, base, args)! }
		.boolean { runtime.call_boolean_member(name, base, args)! }
		.symbol { call_symbol_member(name, base)! }
		else { error('unsupported primitive member ${name}') }
	}
}
