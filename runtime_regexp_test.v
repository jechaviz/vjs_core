module veloscript_core

fn test_runtime_regexp_test_and_flags() {
	result := run('/velo/.test("veloscript") + ":" + /z/.test("veloscript") + ":" + /velo/i.test("VELO");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true'
}

fn test_runtime_regexp_exec_returns_match_and_groups() {
	result := run('var match = /v(elo)(script)?/.exec("veloscript"); match[0] + ":" + match[1] + ":" + match[2];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'veloscript:elo:script'
}

fn test_runtime_regexp_exec_returns_null_on_miss() {
	result := run('/x/.exec("abc") === null;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_regexp_literal_positions_and_division() {
	result := run('function ok() { return /x/.test("x"); } var value = 8 / 2; value + (ok() ? 1 : 0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_regexp_source_flags_and_multiline_dotall() {
	result := run('/a.b/s.test("a\\nb") + ":" + /^b/m.test("a\\nb") + ":" + /velo/i.source + ":" + /velo/i.flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:velo:i'
}

fn test_runtime_regexp_flag_properties() {
	result := run('var a = /a.b/dgimsuy; var b = /x/; a.global + ":" + a.ignoreCase + ":" + a.multiline + ":" + a.dotAll + ":" + a.hasIndices + ":" + a.unicode + ":" + a.sticky + ":" + a.source + ":" + a.flags + ":" + b.global + ":" + b.ignoreCase + ":" + b.multiline + ":" + b.dotAll + ":" + b.hasIndices + ":" + b.unicode + ":" + b.sticky;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:true:true:true:a.b:dgimsuy:false:false:false:false:false:false:false'
}

fn test_runtime_regexp_constructor_and_callable_forms() {
	result := run('var a = new RegExp("v(elo)", "i"); var b = RegExp(/x/g); var c = RegExp(/x/g, "m"); a.test("VELO") + ":" + a.source + ":" + a.flags + ":" + b.flags + ":" + c.flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:v(elo):i:g:m'
}

fn test_runtime_regexp_escape_static_helper() {
	result := run('var escape = RegExp.escape; RegExp.escape("foo.*-bar") + ":" + escape("1abc") + ":" + RegExp.escape("a+b") + ":" + typeof RegExp.escape + ":" + Object.getOwnPropertyNames(RegExp).includes("escape");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '\\x66oo\\.\\*\\x2dbar:\\x31abc:\\x61\\+b:function:true'
}

fn test_runtime_regexp_unicode_and_sticky_flags() {
	result := run('var u = /./u; var ordered = new RegExp("x", "yu"); var r = /a/y; var miss = r.exec("ba") === null; var primed = /a/y; primed.exec("a"); var hit = primed.exec("ba"); u.test("x") + ":" + u.unicode + ":" + u.flags + ":" + ordered.flags + ":" + miss + ":" + hit[0] + "@" + primed.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:u:uy:true:a@2'
}

fn test_runtime_regexp_unicode_sets_flag_seed() {
	result := run('var v = /a/v; var ordered = new RegExp("x", "yv"); v.test("a") + ":" + v.unicodeSets + ":" + v.unicode + ":" + v.flags + ":" + ordered.flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false:v:vy'
}

fn test_runtime_regexp_rejects_unicode_and_unicode_sets_together() {
	result := run('new RegExp("x", "uv");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('mutually exclusive')
}

fn test_runtime_regexp_global_sticky_cursor() {
	result := run('var r = /a/gy; r.exec("a"); var one = r.exec("baad"); var first = one[0] + "@" + r.lastIndex; var two = r.exec("baad"); first + ":" + two[0] + "@" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a@2:a@3'
}

fn test_runtime_regexp_empty_source_and_to_string() {
	result := run('var r = new RegExp("", "im"); r.source + ":" + r.toString() + ":" + r.test("x") + ":" + r.flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '(?:):/(?:)/im:true:im'
}

fn test_runtime_regexp_source_and_to_string_escape_slashes() {
	result := run('var a = new RegExp("a/b", "i"); var b = /a\\/b/g; a.source + ":" + a.toString() + ":" + b.source + ":" + b.toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a\\/b:/a\\/b/i:a\\/b:/a\\/b/g'
}

fn test_runtime_regexp_source_and_to_string_escape_line_terminators() {
	result := run('var lf = new RegExp("\\n", "m"); var cr = new RegExp("\\r"); lf.source + ":" + lf.toString() + ":" + cr.source + ":" + cr.toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '\\n:/\\n/m:\\r:/\\r/'
}

fn test_runtime_regexp_source_escapes_unicode_line_terminators() {
	line_sep := [u8(0xe2), 0x80, 0xa8].bytestr()
	paragraph_sep := [u8(0xe2), 0x80, 0xa9].bytestr()
	assert regexp_source_pattern('a' + line_sep + paragraph_sep + 'b') == 'a\\u2028\\u2029b'
}

fn test_runtime_regexp_source_preserves_bmp_identity_escapes() {
	result := run('var cu = 0x010a; var xx = "\\\\" + String.fromCharCode(cu); var pattern = eval("/" + xx + "/"); pattern.source === xx;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_eval_fast_path_reads_regexp_literals() {
	result := run('var r = eval("/a\\\\/b/i"); r.source + ":" + r.flags + ":" + r.test("A/b");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a\\/b:i:true'
}

fn test_runtime_regexp_annex_b_invalid_control_escape_literal() {
	result := run('var letter = String.fromCharCode(0x10); var source = "\\\\c" + letter; var re = new RegExp(source); (re.exec(source.substring(1)) === null) + ":" + (re.exec(source) !== null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_regexp_annex_b_invalid_control_escape_class() {
	result := run('var source = "[\\\\c]]"; var re = new RegExp(source); (re.exec("\\\\") !== null) + ":" + (re.exec("c") !== null) + ":" + (re.exec("]") !== null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_regexp_annex_b_class_range_rewrite() {
	assert regexp_annex_b_class_range_unions(r'[\d-az]+', '') == r'[0-9az-]+'
	assert regexp_annex_b_class_range_unions(r'[%-\dz]+', '') == r'[%0-9z-]+'
	assert regexp_annex_b_class_range_unions(r'[\s-\dz]+', '') == '[' +
		[u8(` `), 0x09, 0x0a, 0x0b, 0x0c, 0x0d].bytestr() + '0-9z-]+'
}

fn test_runtime_regexp_annex_b_class_ranges_union_non_single_atoms() {
	source := 'var a = /[\\d-az]+/.exec(":a0123456789z-:")[0] === "a0123456789z-"; var b = /[%-\\dz]+/.exec("&%0123456789z-&")[0] === "%0123456789z-"; var c = /[\\s-\\dz]+/.exec("& \\t0123456789z-&")[0] === " \\t0123456789z-"; a + ":" + b + ":" + c;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_regexp_annex_b_quantifiable_assertions() {
	source := 'var text = "a bZ cZZ"; /.(?=Z)*/.exec(text)[0] + ":" + /.(?=Z)+/.exec(text)[0] + ":" + /.(?=Z){2,3}?/.exec(text)[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:b:b'
}

fn test_runtime_regexp_annex_b_quantifiable_negative_assertions() {
	source := 'var text = "aZZZZ bZZZ cZZ dZ e"; /[a-e](?!Z)*/.exec(text)[0] + ":" + /[a-e](?!Z)+/.exec(text)[0] + ":" + /[a-e](?!Z){2,3}?/.exec(text)[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:e:e'
}

fn test_runtime_regexp_character_class_preserves_escaped_brackets() {
	result := run('"A".match(/[0-9A-Za-z_\\$(|)\\[\\]\\/\\\\^]/) !== null;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_regexp_global_exec_updates_last_index_and_resets() {
	result := run('var r = /a/g; var one = r.exec("baad"); var first = one[0] + "@" + r.lastIndex; var two = r.exec("baad"); var second = two[0] + "@" + r.lastIndex; var none = r.exec("baad"); first + ":" + second + ":" + (none === null) + "@" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a@2:a@3:true@0'
}

fn test_runtime_regexp_global_test_updates_last_index() {
	result := run('var r = /a/g; r.test("ba") + ":" + r.lastIndex + ":" + r.test("ba") + ":" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:2:false:0'
}

fn test_runtime_regexp_exec_and_test_default_to_undefined_input_seed() {
	result := run('var hit = /undefined/.exec(); var r = /d/g; r.exec(); /undefined/.test() + ":" + (/x/.exec() === null) + ":" + hit[0] + ":" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:undefined:3'
}

fn test_runtime_regexp_has_indices_exec_seed() {
	result := run('var m = /v(elo)/d.exec("velo"); m.indices[0].join("-") + ":" + m.indices[1].join("-") + ":" + (m.indices.groups === undefined) + ":" + /x/d.hasIndices + ":" + new RegExp("x", "d").flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-4:1-4:true:true:d'
}

fn test_runtime_regexp_compile_reinitializes_receiver() {
	result := run('var r = /abc/gim; r.lastIndex = 23; var same = r.compile(/def/i); (same === r) + ":" + r.lastIndex + ":" + r.toString() + ":" + r.test("DEF");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:0:/def/i:true'
}

fn test_runtime_regexp_compile_invalid_flags_are_catchable() {
	result := run('var r = /abcd/ig; var caught = false; try { r.compile("", "igi"); } catch (e) { caught = e.name === "SyntaxError"; } caught + ":" + r.toString() + ":" + r.test("AbCD");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:/abcd/gi:true'
}

fn test_runtime_regexp_compile_preserves_non_writable_last_index() {
	result := run('var r = /initial/; Object.defineProperty(r, "lastIndex", {value: 45, writable: false}); var caught = false; try { r.compile(/updated/gi); } catch (e) { caught = e.name === "TypeError"; } caught + ":" + r.toString() + ":" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:/updated/gi:45'
}

fn test_runtime_regexp_compile_ignores_regexp_pattern_properties() {
	result := run('var r = /abc/g; var p = /def/i; var count = 0; Object.defineProperties(r, {flags: {get: function() { count += 1; }}}); Object.defineProperties(p, {flags: {get: function() { count += 1; }}}); r.compile(p); count + ":" + r.toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:/def/i'
}

fn test_runtime_regexp_compile_rejects_cross_realm_receivers() {
	result := run('var other = $262.createRealm().global; var r = new RegExp(""); var o = new other.RegExp(""); var a = false; var b = false; try { RegExp.prototype.compile.call(o); } catch (e) { a = e.name === "TypeError"; } try { other.RegExp.prototype.compile.call(r); } catch (e) { b = e.name === "TypeError"; } a + ":" + b + ":" + (o.compile() === o);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_regexp_compile_rejects_subclass_receivers() {
	result := run('var r = new (class extends RegExp {})(""); var a = false; var b = false; try { r.compile(); } catch (e) { a = e.name === "TypeError"; } try { RegExp.prototype.compile.call(r); } catch (e) { b = e.name === "TypeError"; } a + ":" + b;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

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
