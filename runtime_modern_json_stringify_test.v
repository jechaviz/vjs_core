module veloscript_core

fn test_runtime_json_stringify_escapes_control_characters() {
	result := run('var actual = JSON.stringify("a" + String.fromCodePoint(8) + String.fromCodePoint(12) + String.fromCodePoint(1)); var expected = String.fromCharCode(34) + "a\\\\b\\\\f\\\\u0001" + String.fromCharCode(34); actual === expected;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_json_stringify_does_not_escape_forward_slash() {
	result := run('JSON.stringify("a/b");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '"a/b"'
}

fn test_runtime_json_stringify_turns_non_finite_numbers_to_null() {
	result := run('JSON.stringify(NaN) + ":" + JSON.stringify([NaN, Infinity, -Infinity, 1]) + ":" + JSON.stringify({a: NaN, b: Infinity, c: -Infinity});',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'null:[null,null,null,1]:{"a":null,"b":null,"c":null}'
}

fn test_runtime_json_stringify_turns_invalid_dates_to_null() {
	result := run('JSON.stringify(new Date("not a date")) + ":" + JSON.stringify(new Date(Infinity));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'null:null'
}

fn test_runtime_json_stringify_turns_array_undefined_to_null() {
	result := run('JSON.stringify([1, undefined, null]);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '[1,null,null]'
}

fn test_runtime_json_stringify_handles_array_and_object_function_symbol_values() {
	result := run('var s = Symbol("x"); JSON.stringify([function () {}, s, undefined]) + ":" + JSON.stringify({f: function () {}, s: s, u: undefined, keep: 1});',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '[null,null,null]:{"keep":1}'
}
