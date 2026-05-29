module veloscript_core

fn expr_contains_optional(expr Expr) bool {
	if expr.kind == .optional_member || expr.kind == .optional_index || expr.kind == .optional_call {
		return true
	}
	for arg in expr.args {
		if expr_contains_optional(arg) {
			return true
		}
	}
	return false
}

fn args_match_plain_arity(args []Expr, arity int) bool {
	if args.len != arity {
		return false
	}
	for arg in args {
		if arg.kind == .spread {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) call_set_timeout(args []Expr) !Value {
	if !runtime.policy.allow_timers {
		return error('timers blocked by policy')
	}
	delay := if args.len > 1 { int(runtime.eval_expr(args[1])!.number) } else { 0 }
	runtime.ops << dom_op(.timer, '', 'setTimeout', 'callback', delay)
	return number_value(0)
}

fn (mut runtime Runtime) call_super_constructor(args []Expr) !Value {
	parent := runtime.lookup('super')!
	this_value := runtime.lookup('this')!
	if parent.kind == .native_func && parent.text == 'Global.Iterator' {
		runtime.assign_name('this', this_value)
		return this_value
	}
	if is_plain_promise_constructor_value(parent) {
		result := runtime.new_promise_values(runtime.eval_argument_values(args)!, parent)!
		if !runtime.throwing {
			runtime.assign_name('this', result)
		}
		return result
	}
	if is_plain_set_constructor_value(parent) {
		result := runtime.new_set_values(runtime.eval_argument_values(args)!, parent)!
		if !runtime.throwing {
			runtime.assign_name('this', result)
		}
		return result
	}
	if parent.kind != .func {
		return error('super constructor missing')
	}
	result := runtime.call_user_function(parent, args, this_value, true)!
	if !runtime.throwing {
		runtime.assign_name('this', result)
	}
	return result
}

fn (mut runtime Runtime) call_super_method(name string, args []Expr) !Value {
	base := runtime.lookup('super')!
	if base.kind != .object {
		return error('super method base missing')
	}
	this_value := runtime.lookup('this')!
	method := object_property_lookup(base, name)
	if method.kind == .func {
		return runtime.call_user_function(method, args, this_value, false)
	}
	if method.kind == .native_func {
		return runtime.call_native_function(method, args)
	}
	return error('unsupported super method ${name}')
}
