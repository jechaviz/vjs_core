module veloscript_core

fn test_runtime_other_realm_function_sloppy_this_uses_callee_global() {
	source := 'var other = $262.createRealm().global; var fn = new other.Function("return this;"); (fn() === other) + ":" + (fn.call(undefined) === other) + ":" + (fn.call(null) === other);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_other_realm_function_boxes_primitive_this_in_callee_realm() {
	source := 'var other = $262.createRealm().global; var fn = new other.Function("return this;"); var b = fn.call(true); var n = fn.call(1); var s = fn.call(""); (b.constructor === other.Boolean) + ":" + (b instanceof other.Boolean) + ":" + (n.constructor === other.Number) + ":" + (n instanceof other.Number) + ":" + (s.constructor === other.String) + ":" + (s instanceof other.String);'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true:true:true'
}

fn test_runtime_class_constructor_call_throws_type_error() {
	source := 'class C {} assert.throws(TypeError, function () { C(); }); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_derived_constructor_without_super_throws_reference_error() {
	source := 'class C extends Object { constructor() {} } assert.throws(ReferenceError, function () { new C(); }); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_dynamic_function_rejects_invalid_private_identifier() {
	source := 'assert.throws(SyntaxError, function () { new Function("var o = {}; o.#f;"); }); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_proxy_construct_observes_revoked_new_target_realm() {
	source := 'var other = $262.createRealm().global; var handle; var handlers = { get: function() { handle.revoke(); } }; handle = other.Proxy.revocable(function() {}, handlers); var f = handle.proxy; assert.sameValue(typeof f, "function"); assert.throws(TypeError, function() { new f(); }); "ok";'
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
