module veloscript_core

fn test_runtime_strict_equality_primitive_fast_paths() {
	source := 'var s = Symbol("x"); [undefined === undefined, null === null, true === true, false === true, "x" === "x", 1 === 1, NaN === NaN, 0 === -0, 10n === BigInt(10), s === s, Symbol("x") === Symbol("x")].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:false:true:true:false:true:true:true:false'
}
