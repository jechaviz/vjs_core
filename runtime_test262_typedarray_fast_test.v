module veloscript_core

fn test_runtime_test262_typed_array_fast_path_supports_immutable_factory() {
	source := 'function testWithAllTypedArrayConstructors(f, constructors, include, exclude) { throw new Test262Error("slow path"); } var seen = ""; testWithAllTypedArrayConstructors(function(TA, makeArg) { var buffer = makeArg(2); if (TA === Float64Array || TA === Uint8Array) { seen += TA.name + ":" + buffer.immutable + ":" + buffer.byteLength + ";"; } }, null, ["immutable"]); seen;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'Float64Array:true:16;Uint8Array:true:2;'
}
