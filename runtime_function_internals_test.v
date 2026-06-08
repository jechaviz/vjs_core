module veloscript_core

fn test_runtime_other_realm_function_sloppy_this_uses_callee_global() {
	source := 'var other = $262.createRealm().global; var fn = new other.Function("return this;"); (fn() === other) + ":" + (fn.call(undefined) === other) + ":" + (fn.call(null) === other);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_class_constructor_call_throws_type_error() {
	source := 'class C {} assert.throws(TypeError, function () { C(); }); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_derived_constructor_return_non_object_throws_type_error() {
	source := 'class C extends Object { constructor() { return null; } } assert.throws(TypeError, function () { new C(); }); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}
