module veloscript_core

fn (mut runtime Runtime) call_function_like_member(target Expr, base Value, args []Expr, optional_method bool) !Value {
	if stored_own_property_exists(base, target.value) {
		method := runtime.object_get_property_value(base, target.value)!
		if runtime.throwing {
			return undefined_value()
		}
		if method.kind == .func {
			return runtime.call_user_function(method, args, base, false)!
		}
		if method.kind == .native_func {
			return runtime.call_native_function_values_with_this(method,
				runtime.eval_argument_values(args)!, base)
		}
		if optional_method && method.is_nullish() {
			return undefined_value()
		}
		return runtime.throw_type_error('${target.value} is not callable')
	}
	prototype_method := runtime.current_function_prototype_member(target.value)
	if prototype_method.kind == .func {
		return runtime.call_user_function(prototype_method, args, base, false)!
	}
	if prototype_method.kind == .native_func {
		return runtime.call_native_function_values_with_this(prototype_method,
			runtime.eval_argument_values(args)!, base)
	}
	if prototype_method.kind != .undefined {
		if optional_method && prototype_method.is_nullish() {
			return undefined_value()
		}
		return runtime.throw_type_error('${target.value} is not callable')
	}
	if has_function_member(target.value) {
		return runtime.call_function_member(target.value, base, args)
	}
	if is_object_prototype_builtin(target.value) {
		return runtime.call_object_prototype_member(target.value, base, args)
	}
	if optional_method {
		return undefined_value()
	}
	return error('unsupported function static ${target.value}')
}
