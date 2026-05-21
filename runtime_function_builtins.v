module veloscript_core

const bound_function_native = '__bound_function__'

struct BoundFunctionSlot {
	target   Value
	this_arg Value
	args     []Value
}

fn has_function_member(name string) bool {
	return name == 'call' || name == 'apply' || name == 'bind'
}

fn function_member_value(name string) Value {
	if has_function_member(name) {
		return native_function_value('Function.prototype.${name}', 0)
	}
	return undefined_value()
}

fn (mut runtime Runtime) call_function_member(name string, target Value, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	return match name {
		'call' { runtime.function_call_values(target, values) }
		'apply' { runtime.function_apply_values(target, values) }
		'bind' { runtime.function_bind_values(target, values) }
		else { error('unsupported Function.prototype.${name}') }
	}
}

fn (mut runtime Runtime) function_call_values(target Value, values []Value) !Value {
	this_arg := if values.len > 0 { values[0] } else { undefined_value() }
	call_args := if values.len > 1 { values[1..] } else { []Value{} }
	return runtime.call_callable_value(target, call_args, this_arg)
}

fn (mut runtime Runtime) function_apply_values(target Value, values []Value) !Value {
	this_arg := if values.len > 0 { values[0] } else { undefined_value() }
	if values.len < 2 || values[1].kind == .undefined || values[1].kind == .null {
		return runtime.call_callable_value(target, []Value{}, this_arg)
	}
	if values[1].kind != .array {
		return error('Function.prototype.apply argumentsList must be an array')
	}
	return runtime.call_callable_value(target, values[1].items, this_arg)
}

fn (mut runtime Runtime) function_bind_values(target Value, values []Value) !Value {
	this_arg := if values.len > 0 { values[0] } else { undefined_value() }
	bound_args := if values.len > 1 { values[1..] } else { []Value{} }
	slot := runtime.bound_functions.len
	runtime.bound_functions << BoundFunctionSlot{
		target:   target
		this_arg: this_arg
		args:     bound_args.clone()
	}
	return native_function_value(bound_function_native, slot)
}

fn is_bound_function(func Value) bool {
	return func.kind == .native_func && func.text == bound_function_native
}

fn (mut runtime Runtime) call_bound_function_values(func Value, args []Value) !Value {
	slot := int(func.number)
	if slot < 0 || slot >= runtime.bound_functions.len {
		return error('invalid bound function slot')
	}
	bound := runtime.bound_functions[slot]
	mut call_args := bound.args.clone()
	call_args << args
	return runtime.call_callable_value(bound.target, call_args, bound.this_arg)
}

fn (mut runtime Runtime) call_callable_value(target Value, args []Value, this_arg Value) !Value {
	if target.kind == .func {
		return runtime.call_user_function_values(target, args, this_arg, false)
	}
	if target.kind == .native_func {
		return runtime.call_native_function_values(target, args)
	}
	return error('target is not callable')
}
