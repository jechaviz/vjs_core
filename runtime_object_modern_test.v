module veloscript_core

fn test_runtime_object_is_same_value() {
	result := run('Object.is(NaN, NaN) + ":" + Object.is(0, -0) + ":" + Object.is("x", "x") + ":" + Object.is(1, "1");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true:false'
}

fn test_runtime_object_from_entries_arrays_and_maps() {
	result := run('var a = Object.fromEntries([["x", 1], ["y", 2]]); var m = new Map([["a", 3], ["b", 4]]); var b = Object.fromEntries(m); a.x + ":" + a.y + ":" + b.a + ":" + b.b;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:3:4'
}

fn test_runtime_object_modern_static_methods_are_readable() {
	result := run('typeof Object.is + ":" + typeof Object.fromEntries + ":" + Object.keys(Object).length + ":" + Object.getOwnPropertyNames(Object).includes("is");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:0:true'
}
