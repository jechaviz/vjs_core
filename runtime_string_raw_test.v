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

fn test_runtime_string_raw_tagged_template() {
	result := run(r'String.raw`a${1}b${2}c`;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a1b2c'
}

fn test_runtime_user_tagged_template_receives_strings_and_substitutions() {
	result := run(r'function tag(strings, a, b) { return strings[0] + ":" + strings[1] + ":" + strings[2] + ":" + strings.raw[0] + ":" + a + ":" + b; } tag`x${1 + 2}y${"z"}w`;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'x:y:w:x:3:z'
}
