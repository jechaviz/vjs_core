module veloscript_core

fn test_runtime_string_raw_static() {
	result := run('String.raw({raw: ["a", "b", "c"]}, 1, 2);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a1b2c'
}

fn test_runtime_string_raw_detached_and_readable() {
	result := run('var raw = String.raw; raw({raw: ["x", "y"]}, "Q") + ":" + typeof String.raw + ":" + Object.getOwnPropertyNames(String).includes("raw");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'xQy:function:true'
}
