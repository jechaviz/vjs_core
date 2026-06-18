module vjs_core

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
	if target.kind == .identifier && (target.value == 'setTimeout' || target.value == 'setInterval') {
		return runtime.call_set_timeout(expr.args[1..])!
	}
	if target.kind == .identifier && target.value == 'getComputedStyle' {
		return runtime.call_get_computed_style(expr.args[1..])!
	}
	if target.kind == .identifier && target.value == 'queueMicrotask' {
		return runtime.call_queue_microtask(expr.args[1..])!
	}
	if target.kind == .identifier && target.value == 'structuredClone' {
		return runtime.call_structured_clone(expr.args[1..])!
	}
	if runtime.policy.test262_harness_accelerators && target.kind == .identifier
		&& target.value == 'getWellKnownIntrinsicObject' {
		return runtime.call_test262_well_known_intrinsic(expr.args[1..])
	}
	if target.kind == .identifier && target.value == 'super' {
		return runtime.call_super_constructor(expr.args[1..])!
	}
	value := runtime.eval_expr(target)!
	if is_callable(value) {
		result := runtime.call_callable_value(value, runtime.eval_argument_values(expr.args[1..])!,
			undefined_value())!
		runtime.write_back_first_argument_update(value, expr.args[1..])
		return result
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
	if is_callable(value) {
		result := runtime.call_callable_value(value, runtime.eval_argument_values(expr.args[1..])!,
			undefined_value())!
		runtime.write_back_first_argument_update(value, expr.args[1..])
		return result
	}
	if function_prototype_callable_value(value) {
		return runtime.call_function_prototype_object(expr.args[1..])
	}
	return runtime.throw_type_error('value is not callable')
}

fn (mut runtime Runtime) write_back_first_argument_update(target Value, arg_exprs []Expr) {
	if !runtime.last_call_this_updated || !native_call_updates_first_argument(target)
		|| arg_exprs.len == 0 {
		return
	}
	name := call_receiver_writeback_name(arg_exprs[0])
	if name != '' {
		runtime.assign_name(name, runtime.last_call_this_value)
	}
	runtime.last_call_this_updated = false
	runtime.last_call_this_value = undefined_value()
}
