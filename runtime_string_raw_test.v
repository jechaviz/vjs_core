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

fn test_runtime_string_raw_uses_to_string_conversion() {
	source := 'var calls = 0; var segment = { toString: function() { calls++; return "A"; } }; var sub = { toString: function() { calls++; return "B"; } }; var symbol = ""; try { String.raw({raw: [segment]}, Symbol("s")); } catch (e) { symbol = e.name; } String.raw({raw: [segment, "C"]}, sub) + ":" + calls + ":" + symbol;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ABC:3:TypeError'
}

fn test_runtime_string_raw_accepts_array_like_raw() {
	source := 'String.raw({raw: {0: "a", 1: "b", 2: "c", length: 3}}, 1, 2) + ":" + String.raw({raw: "xy"}, "Q") + ":" + String.raw({raw: {length: 0}}, "ignored");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a1b2c:xQy:'
}

fn test_runtime_string_raw_rejects_missing_template() {
	result := run('String.raw();', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('TypeError')
}

fn test_runtime_user_tagged_template_receives_strings_and_substitutions() {
	result := run(r'function tag(strings, a, b) { return strings[0] + ":" + strings[1] + ":" + strings[2] + ":" + strings.raw[0] + ":" + a + ":" + b; } tag`x${1 + 2}y${"z"}w`;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'x:y:w:x:3:z'
}
