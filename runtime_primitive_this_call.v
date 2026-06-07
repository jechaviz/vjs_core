module veloscript_core

fn (mut runtime Runtime) call_callable_value_preserving_primitive_this(target Value, args []Value, this_arg Value) !Value {
	if target.kind == .func && is_primitive_value(this_arg) && !this_arg.is_nullish() {
		return runtime.call_user_function_values_raw_this(target, args, this_arg)
	}
	return runtime.call_callable_value(target, args, this_arg)
}
