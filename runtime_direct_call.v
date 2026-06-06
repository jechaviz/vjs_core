module veloscript_core

fn (mut runtime Runtime) call(expr Expr) !Value {
	if expr.args.len == 0 {
		return error('call target missing')
	}
	target := expr.args[0]
	if target.kind == .member || target.kind == .optional_member {
		return runtime.call_member(target, expr.args[1..])!
	}
	if target.kind == .index {
		return runtime.call_index_member(target, expr.args[1..])!
	}
	if target.kind == .optional_index {
		return runtime.call_index_member_optional_base(target, expr.args[1..])!
	}
	if target.kind == .identifier && target.value == 'setTimeout' {
		return runtime.call_set_timeout(expr.args[1..])!
	}
	if runtime.policy.test262_harness_accelerators && target.kind == .identifier
		&& target.value == 'getWellKnownIntrinsicObject' {
		return runtime.call_test262_well_known_intrinsic(expr.args[1..])
	}
	if target.kind == .identifier && target.value == 'super' {
		return runtime.call_super_constructor(expr.args[1..])!
	}
	value := runtime.eval_expr(target)!
	if value.kind == .func {
		return runtime.call_user_function(value, expr.args[1..], undefined_value(), false)!
	}
	if value.kind == .native_func {
		return runtime.call_native_function(value, expr.args[1..])!
	}
	if function_prototype_callable_value(value) {
		return runtime.call_function_prototype_object(expr.args[1..])
	}
	return runtime.throw_type_error('value is not callable')
}

fn (mut runtime Runtime) optional_call(expr Expr) !Value {
	if expr.args.len == 0 {
		return error('optional call target missing')
	}
	target := expr.args[0]
	if target.kind == .member || target.kind == .optional_member {
		return runtime.call_member_optional(target, expr.args[1..])!
	}
	if target.kind == .index || target.kind == .optional_index {
		return runtime.call_index_member_optional(target, expr.args[1..])!
	}
	value := runtime.eval_expr(target)!
	if value.is_nullish() {
		return undefined_value()
	}
	if value.kind == .func {
		return runtime.call_user_function(value, expr.args[1..], undefined_value(), false)!
	}
	if value.kind == .native_func {
		return runtime.call_native_function(value, expr.args[1..])!
	}
	if function_prototype_callable_value(value) {
		return runtime.call_function_prototype_object(expr.args[1..])
	}
	return runtime.throw_type_error('value is not callable')
}
