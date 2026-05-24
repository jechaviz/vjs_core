module veloscript_core

fn test_runtime_global_uri_functions_encode_decode_utf8() {
	source := 'var snow = String.fromCodePoint(9731); var enc = encodeURIComponent; var dec = globalThis.decodeURIComponent; encodeURI("https://x.test/a b?x=1&mark=" + snow) + "|" + enc("a b&" + snow) + "|" + (decodeURI("https://x.test/a%20b?x=1&mark=%E2%98%83") === "https://x.test/a b?x=1&mark=" + snow) + "|" + (dec("a%20b%26%E2%98%83") === "a b&" + snow);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'https://x.test/a%20b?x=1&mark=%E2%98%83|a%20b%26%E2%98%83|true|true'
}

fn test_runtime_decode_uri_preserves_reserved_escapes() {
	result := run('decodeURI("%3F%23%2F%24%26%2B%2C%3A%3B%3D%40%20") + "x|" + decodeURIComponent("%3F%23%2F%24%26%2B%2C%3A%3B%3D%40%20") + "x";',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '%3F%23%2F%24%26%2B%2C%3A%3B%3D%40 x|?#/$&+,:;=@ x'
}

fn test_runtime_decode_uri_rejects_malformed_escape() {
	result := run('decodeURIComponent("%E0%A4%A");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('URI malformed')
}

fn test_runtime_global_constructors_support_detached_calls() {
	result := run('var n = globalThis.Number; var s = window.String; var b = Boolean; var e = globalThis.Error; n("42") + ":" + s(7) + ":" + b("") + ":" + e("boom").message + ":" + typeof Number + ":" + typeof globalThis.Boolean + ":" + (e("boom") instanceof Error);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '42:7:false:boom:function:function:true'
}
