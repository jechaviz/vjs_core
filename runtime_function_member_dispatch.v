module veloscript_core

fn (mut runtime Runtime) call_function_like_member(target Expr, base Value, args []Expr, optional_method bool) !Value {
	if base.kind == .native_func && base.text == 'Global.import' && target.value == 'source' {
		return runtime.dynamic_import_source_promise(runtime.eval_argument_values(args)!)
	}
	if base.kind == .native_func && base.text == 'Global.import' && target.value == 'defer' {
		return runtime.dynamic_import_defer_promise(runtime.eval_argument_values(args)!)
	}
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
		if function_prototype_callable_value(method) {
			return runtime.call_function_prototype_object(args)
		}
		if optional_method && method.is_nullish() {
			return undefined_value()
		}
		return runtime.throw_type_error('${target.value} is not callable')
	}
	if base.kind in [.func, .native_func] && has_property(base, target.value) {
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
		if function_prototype_callable_value(method) {
			return runtime.call_function_prototype_object(args)
		}
		if optional_method && method.is_nullish() {
			return undefined_value()
		}
		return runtime.throw_type_error('${target.value} is not callable')
	}
	if base.kind == .native_func && is_typed_array_native(base.text)
		&& has_property(base, target.value) {
		method := runtime.object_get_property_value(base, target.value)!
		if runtime.throwing {
			return undefined_value()
		}
		if method.kind == .native_func {
			return runtime.call_native_function_values_with_this(method,
				runtime.eval_argument_values(args)!, base)
		}
		if method.kind == .func {
			return runtime.call_user_function(method, args, base, false)!
		}
		if optional_method && method.is_nullish() {
			return undefined_value()
		}
		return runtime.throw_type_error('${target.value} is not callable')
	}
	prototype_method := runtime.current_function_prototype_member(target.value)
	if target.value == 'call' && is_function_prototype_native(prototype_method.text) {
		return runtime.call_function_call_member(base, args)
	}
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

fn (mut runtime Runtime) call_function_call_member(target Value, args []Expr) !Value {
	this_name := if args.len > 0 { function_call_this_binding_name(args[0]) } else { '' }
	values := runtime.eval_argument_values(args)!
	this_arg := if values.len > 0 { values[0] } else { undefined_value() }
	call_args := if values.len > 1 { values[1..] } else { []Value{} }
	result, updated_this, updated := runtime.call_callable_value_with_this_update(target,
		call_args, this_arg)!
	if updated && native_call_updates_first_argument(target) && args.len > 1 {
		name := call_receiver_writeback_name(args[1])
		if name != '' {
			runtime.assign_name(name, updated_this)
		}
	}
	if this_name != '' && updated && function_call_updates_named_this(target) {
		runtime.assign_name(this_name, updated_this)
	}
	if runtime.throwing || this_name == '' {
		return result
	}
	if native_call_result_replaces_this(target) {
		runtime.assign_name(this_name, result)
		return result
	}
	if function_call_updates_named_this(target) && !updated {
		runtime.assign_name(this_name, updated_this)
	}
	return result
}

fn function_call_this_binding_name(expr Expr) string {
	if expr.kind != .identifier {
		return ''
	}
	if is_unassignable_call_receiver_name(expr.value) {
		return ''
	}
	return expr.value
}

fn native_call_result_replaces_this(target Value) bool {
	return should_write_back_call_receiver(target)
}

fn function_call_updates_named_this(target Value) bool {
	return target.kind == .func || native_call_updates_this(target)
}
