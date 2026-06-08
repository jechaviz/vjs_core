module veloscript_core

fn test_runtime_strict_function_caller_and_arguments_throw() {
	source := '"use strict"; function fn() {} assert.throws(TypeError, function () { fn.caller; }); assert.throws(TypeError, function () { fn.arguments; }); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_strict_function_restricted_descriptor_is_accessor() {
	source := '"use strict"; function fn() {} var d = Object.getOwnPropertyDescriptor(fn, "caller"); var caught = ""; try { d.get(); } catch (e) { caught = e.name; } typeof d.get + ":" + typeof d.set + ":" + d.enumerable + ":" + d.configurable + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:function:false:true:TypeError'
}

fn test_runtime_non_strict_function_caller_still_reports_dynamic_caller() {
	source := 'function outer() { return inner(); } function inner() { return inner.caller === outer; } outer();'
	result := run(source, empty_dom(), RuntimePolicy{})
	assert result.ok, result.error
	assert result.value.display() == 'true'
}
