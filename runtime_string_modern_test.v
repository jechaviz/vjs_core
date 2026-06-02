module veloscript_core

fn test_runtime_string_at_supports_negative_indexes() {
	result := run('"abc".at(-1) + ":" + "abc".at(9);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'c:undefined'
}

fn test_runtime_string_repeat() {
	result := run('"ab".repeat(3) + ":" + "x".repeat("3") + ":" + "x".repeat(NaN) + ":" + "x".repeat(-0.5);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ababab:xxx::'
}

fn test_runtime_string_repeat_rejects_infinite_count() {
	result := run('"x".repeat(Infinity);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('repeat count') || result.error.contains('string length')
}

fn test_runtime_string_padding_helpers() {
	result := run('"7".padStart("3", 0) + ":" + "7".padEnd("3", 0) + ":" + "x".padStart(4, undefined);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '007:700:   x'
}

fn test_runtime_string_padding_uses_utf16_length() {
	source := 'var nbsp = String.fromCodePoint(160); var face = String.fromCodePoint(128512); (nbsp.padStart(2, ".") === "." + nbsp) + ":" + (face.padEnd(3, ".") === face + ".") + ":" + ("x".padStart(3, nbsp) === nbsp + nbsp + "x");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_string_concat_uses_to_string_conversion() {
	source := 'var calls = 0; var value = { toString: function() { calls++; return "B"; } }; var symbol = ""; try { "A".concat(Symbol("s")); } catch (e) { symbol = e.name; } "A".concat(value, "C") + ":" + calls + ":" + symbol;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ABC:1:TypeError'
}
