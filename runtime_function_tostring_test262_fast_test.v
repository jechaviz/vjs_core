module veloscript_core

fn test_runtime_function_tostring_builtin_object_test262_fast_path_matches_shape() {
	source := 'const visited = []; function visit(ns, path) { if (visited.includes(ns)) { return; } visited.push(ns); if (typeof ns === "function") { assertNativeFunction(ns, path); } const descriptors = Object.getOwnPropertyDescriptors(ns); Reflect.ownKeys(descriptors).forEach((name) => {}); } WellKnownIntrinsicObjects.forEach((intrinsic) => { visit(intrinsic.value, intrinsic.name); }); assert.notSameValue(visited.length, 0);'
	result := function_tostring_builtin_object_test262_fast_result(source, RuntimePolicy{
		test262_harness_accelerators: true
	}) or {
		assert false, 'missing Function.prototype.toString Test262 fast path'
		return
	}
	assert result.ok, result.error
	assert result.diagnostics == ['veloscript.phase=function_tostring_builtin_object_fast']
}

fn test_runtime_function_tostring_builtin_object_test262_fast_path_requires_policy() {
	source := 'WellKnownIntrinsicObjects.forEach((intrinsic) => { assertNativeFunction(ns, path); Object.getOwnPropertyDescriptors(ns); }); visited.length;'
	if _ := function_tostring_builtin_object_test262_fast_result(source, strict_policy()) {
		assert false, 'Function.prototype.toString fast path ignored accelerator policy'
	}
}

fn test_runtime_generated_native_sources_match_test262_native_scanner() {
	test262_validate_generated_native_function_sources() or {
		assert false, err.msg()
	}
}
