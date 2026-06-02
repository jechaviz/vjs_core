module veloscript_core

fn test_runtime_regexp_symbol_split_observes_match_getter_recompile() {
	result := run('var r = /a/; Object.defineProperty(r, Symbol.match, {get: function() { r.compile("b"); }}); var out = r[Symbol.split]("abba"); out.length + ":" + out[0] + ":" + out[1] + ":" + out[2];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:a::a'
}

fn test_runtime_regexp_symbol_split_uses_splitter_before_limit_side_effect() {
	result := run('var r = /a/; var limit = {valueOf: function() { r.compile("b"); return -1; }}; var out = r[Symbol.split]("abba", limit); out.length + ":" + out[0] + ":" + out[1] + ":" + out[2];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3::bb:'
}

fn test_runtime_regexp_symbol_split_uses_runtime_string_and_limit_coercion() {
	source := 'var calls = []; var r = /a/; var text = { toString: function() { calls.push("text"); return "abba"; } }; var limit = { valueOf: function() { calls.push("limit"); return Infinity; } }; var symbol = ""; try { r[Symbol.split](Symbol("x")); } catch (e) { symbol = e.name; } var bigint = ""; try { r[Symbol.split]("abba", 1n); } catch (e) { bigint = e.name; } var out = r[Symbol.split](text, limit); out.length + ":" + calls.join(",") + ":" + symbol + ":" + bigint;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:text,limit:TypeError:TypeError'
}

fn test_runtime_regexp_bmp_escape_program_fast_path() {
	source := 'for (var cu = 0; cu <= 0xffff; ++cu) { var Elimination = false; var LineTerminator = false; if ((Elimination || LineTerminator ) === false) { var xx = "\\\\" + String.fromCharCode(cu); var pattern = eval("/" + xx + "/"); assert.sameValue(pattern.source, xx, "Code unit"); } }'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes: 2048
		max_steps:        1
		max_runtime_ms:   1
		max_dom_nodes:    128
	})
	assert result.ok
	assert result.diagnostics[0] == 'veloscript.phase=regexp_bmp_fast'
}

fn test_runtime_regexp_annex_b_named_escape_identity_fallbacks() {
	result := run('/\\k<a>/.test("k<a>") + ":" + /\\k<4>/.test("k<4>") + ":" + /\\k<a/.test("k<a") + ":" + /\\k/.test("k") + ":" + /(?<a>\\a)/.test("a") + ":" + /\\k<a>(<a>x)/.test("k<a><a>x") + ":" + /\\k<a>\\1/.test("k<a>\\x01") + ":" + /\\1(b)\\k<a>/.test("bk<a>");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:true:true:true:true'
}

fn test_runtime_regexp_annex_b_named_escape_with_lookbehind() {
	result := run('/\\k<a>(?<=>)a/.test("k<a>a") + ":" + /(?<=>)\\k<a>/.test(">k<a>") + ":" + /\\k<a>(?<!a)a/.test("k<a>a") + ":" + /(?<!a>)\\k<a>/.test("k<a>");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true'
}
