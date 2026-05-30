module veloscript_core

fn test_runtime_test262_typed_array_fast_path_supports_immutable_factory() {
	source := 'function testWithAllTypedArrayConstructors(f, constructors, include, exclude) { throw new Test262Error("slow path"); } var seen = ""; testWithAllTypedArrayConstructors(function(TA, makeArg) { var buffer = makeArg(2); if (TA === Float64Array || TA === Uint8Array) { seen += TA.name + ":" + buffer.immutable + ":" + buffer.byteLength + ";"; } }, null, ["immutable"]); seen;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'Float64Array:true:16;Uint8Array:true:2;'
}

fn test_runtime_test262_typed_array_constructor_fast_path_resizable_source() {
	source := 'function AllBigIntMatchedCtorCombinations(test) {} AllBigIntMatchedCtorCombinations((targetCtor, sourceCtor) => { const rab = CreateResizableArrayBuffer(4 * sourceCtor.BYTES_PER_ELEMENT, 8 * sourceCtor.BYTES_PER_ELEMENT); const fixedLength = new sourceCtor(rab, 0, 4); const fixedLengthWithOffset = new sourceCtor(rab, 2 * sourceCtor.BYTES_PER_ELEMENT, 2); const lengthTracking = new sourceCtor(rab, 0); const lengthTrackingWithOffset = new sourceCtor(rab, 2 * sourceCtor.BYTES_PER_ELEMENT); new targetCtor(fixedLength); new targetCtor(lengthTrackingWithOffset); rab.resize(3 * sourceCtor.BYTES_PER_ELEMENT); rab.resize(1 * sourceCtor.BYTES_PER_ELEMENT); rab.resize(0); rab.resize(6 * sourceCtor.BYTES_PER_ELEMENT); });'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
		max_runtime_ms:               1
	})
	assert result.ok, result.error
	assert 'veloscript.phase=typed_array_constructor_resizable_source_fast' in result.diagnostics
}
