module veloscript_core

fn test_runtime_test262_assert_throws_preserves_callback_side_effects() {
	source := 'function assert(value) { if (!value) throw new Test262Error("slow"); } assert.throws = function() { throw new Test262Error("slow throws"); }; var log = []; assert.throws(TypeError, function() { log.push("before"); throw new TypeError(); }); log.join("|");'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'before'
}

fn test_runtime_test262_assert_throws_matches_custom_constructor_instances() {
	source := 'function assert(value) { if (!value) throw new Test262Error("slow"); } assert.throws = function() { throw new Test262Error("slow throws"); }; function Sentinel() {} assert.throws(Sentinel, function() { throw new Sentinel(); }); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}
