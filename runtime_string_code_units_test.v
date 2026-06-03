module veloscript_core

fn test_runtime_string_char_code_at() {
	result := run('"ABC".charCodeAt(1) + ":" + "ABC".charCodeAt(99) + ":" + "ABC".codePointAt(99);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '66:NaN:undefined'
}

fn test_runtime_string_code_point_at() {
	result := run('var s = String.fromCodePoint(128512); s.charCodeAt(0) + ":" + s.charCodeAt(1) + ":" + s.codePointAt(0) + ":" + s.codePointAt(1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '55357:56832:128512:56832'
}

fn test_runtime_string_char_at_and_at_use_utf16_units() {
	result := run('var s = String.fromCodePoint(128512); s.charAt(0).charCodeAt(0) + ":" + s.charAt(1).charCodeAt(0) + ":" + s.at(-1).charCodeAt(0) + ":" + (s.at(2) === undefined) + ":" + (s.charAt(2) === "") + ":" + s.length + ":" + s[0].charCodeAt(0) + ":" + s[1].charCodeAt(0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '55357:56832:56832:true:true:2:55357:56832'
}

fn test_runtime_string_from_code_point_static_is_readable() {
	result := run('var cp = String.fromCodePoint; cp(86, 83) + ":" + typeof String.fromCodePoint + ":" + Object.getOwnPropertyNames(String).includes("fromCodePoint");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'VS:function:true'
}

fn test_runtime_string_from_char_code_uses_utf16_code_units() {
	result := run('var ch = String.fromCharCode(0x010a); ch.charCodeAt(0) + ":" + (ch === String.fromCodePoint(0x010a)) + ":" + String.fromCharCode(65537).charCodeAt(0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '266:true:1'
}
