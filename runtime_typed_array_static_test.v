module veloscript_core

fn test_runtime_typed_array_from_and_of_statics() {
	result := run('var a = Uint8Array.from([256, 5]); var b = Float64Array.of(1, 2.5); a.join("-") + ":" + b.join("-") + ":" + typeof Uint8Array.from;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-5:1-2.5:function'
}

fn test_runtime_typed_array_from_iterable_uses_single_iterator_method_get() {
	source := 'var gets = 0; var calls = 0; var constructed = 0; var custom = new Float64Array(1); function C(len) { constructed = len; return custom; } var src = Object.defineProperty({}, Symbol.iterator, { get: function() { gets++; return function() { calls++; return ["4"][Symbol.iterator](); }; } }); var out = Float64Array.from.call(C, src, function(value) { return value + value; }); gets + ":" + calls + ":" + constructed + ":" + out[0] + ":" + out.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:1:1:44:1'
}

fn test_runtime_uint8_array_hex_static_and_member_helpers() {
	result := run('var bytes = Uint8Array.fromHex("0aff"); var target = new Uint8Array(3); var report = target.setFromHex("0102ff"); bytes.toHex() + ":" + bytes.join("-") + ":" + report.read + ":" + report.written + ":" + target.toHex() + ":" + typeof Uint8Array.fromHex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0aff:10-255:6:3:0102ff:function'
}

fn test_runtime_uint8_array_base64_static_and_member_helpers() {
	result := run('var bytes = Uint8Array.fromBase64("AQID"); var target = new Uint8Array(2); var report = target.setFromBase64("ChQ="); bytes.toBase64() + ":" + bytes.join("-") + ":" + report.read + ":" + report.written + ":" + target.toBase64() + ":" + typeof Uint8Array.fromBase64;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'AQID:1-2-3:4:2:ChQ=:function'
}

fn test_runtime_uint8_array_from_base64_rejects_invalid_input() {
	result := run('Uint8Array.fromBase64("!!!!");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('invalid base64 digit')
}

fn test_runtime_uint8_array_from_hex_rejects_invalid_input() {
	result := run('Uint8Array.fromHex("0xzz");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('invalid hex digit')
}
