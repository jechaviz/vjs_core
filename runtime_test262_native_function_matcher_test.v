module veloscript_core

fn test_runtime_test262_native_function_source_fast_path_accepts_generated_native_text() {
	source := 'const validateNativeFunctionSource = function(source) { throw new Test262Error("slow"); }; validateNativeFunctionSource("function/* */AggregateError(){[native/* */code]}");'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1000
	})
	assert result.ok, result.error
	assert result.value.kind == .undefined
}

fn test_runtime_test262_native_function_source_fast_path_rejects_invalid_text() {
	source := 'const validateNativeFunctionSource = function(source) { return "slow"; }; var caught = ""; try { validateNativeFunctionSource("not native"); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1000
	})
	assert result.ok, result.error
	assert result.value.display() == 'SyntaxError'
}

fn test_runtime_test262_native_function_source_fast_path_requires_harness_policy() {
	source := 'const validateNativeFunctionSource = function(source) { return "slow"; }; validateNativeFunctionSource("function(){}");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'slow'
}
