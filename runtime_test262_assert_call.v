module veloscript_core

fn (mut runtime Runtime) call_test262_assert_member_fast(native Value, args []Expr) !Value {
	values := runtime.eval_argument_values(args)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.call_callable_value(native, values, runtime.lookup('assert') or {
		undefined_value()
	})
}
