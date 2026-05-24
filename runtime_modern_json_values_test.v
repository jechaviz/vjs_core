module veloscript_core

fn test_runtime_json_stringify_omits_undefined_object_fields() {
	result := run('JSON.stringify({a: undefined, b: 1});', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '{"b":1}'
}

fn test_runtime_json_stringify_supports_replacer_array_and_space() {
	source := 'var nl = String.fromCharCode(10); var q = String.fromCharCode(34); var pretty = JSON.stringify({a: 1, b: [2]}, null, 2); var expected = "{" + nl + "  " + q + "a" + q + ": 1," + nl + "  " + q + "b" + q + ": [" + nl + "    2" + nl + "  ]" + nl + "}"; (pretty === expected) + ":" + JSON.stringify({a: 1, b: 2, c: 3}, ["c", "a", "c"]) + ":" + JSON.stringify({a: {a: 1, b: 2}, b: 3}, ["a"]);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:{"c":3,"a":1}:{"a":{"a":1}}'
}

fn test_runtime_json_stringify_root_undefined_returns_undefined() {
	result := run('JSON.stringify(undefined);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_json_raw_json_seed() {
	result := run('var raw = JSON.rawJSON("123"); JSON.stringify({a: raw, b: [JSON.rawJSON("true"), null]}) + ":" + raw.rawJSON + ":" + JSON.isRawJSON(raw) + ":" + JSON.isRawJSON({});',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '{"a":123,"b":[true,null]}:123:true:false'
}

fn test_runtime_json_raw_json_rejects_composite_text() {
	result := run('JSON.rawJSON("[1]");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error == 'JSON.rawJSON requires primitive JSON text'
}

fn test_runtime_json_stringify_rejects_bigint_values() {
	result := run('JSON.stringify({n: BigInt(42), x: 1});', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('BigInt')
}
