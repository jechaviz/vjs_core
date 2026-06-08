module veloscript_core

fn test_runtime_function_constructor_rejects_eval_arguments_params_when_body_strict() {
	source := 'assert.throws(SyntaxError, function () { Function("eval", "\\"use strict\\";"); }); assert.throws(SyntaxError, function () { Function("arguments", "\\"use strict\\";"); }); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_function_constructor_allows_eval_arguments_params_when_body_non_strict() {
	source := '"use strict"; var f = Function("eval", "arguments", "return eval + arguments;"); f(2, 3);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5'
}

fn test_runtime_function_constructor_non_strict_call_uses_global_this() {
	source := 'var value = Function("var x = 1; this.y = 2; return \\"OK\\";")(); value + ":" + typeof x + ":" + y;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'OK:undefined:2'
}
