module veloscript_core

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

fn test_runtime_regexp_function_returns_same_regexp_without_flags() {
	source := 'var r = /x/g; var same = RegExp(r); var copy = RegExp(r, "i"); var constructed = new RegExp(r); [same === r, Object.is(same, r), copy === r, constructed === r, copy.flags, constructed.flags].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:false:i:g'
}

fn test_runtime_regexp_escape_static_helper() {
	result := run('var escape = RegExp.escape; RegExp.escape("foo.*-bar") + ":" + escape("1abc") + ":" + RegExp.escape("a+b") + ":" + typeof RegExp.escape + ":" + Object.getOwnPropertyNames(RegExp).includes("escape");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '\\x66oo\\.\\*\\x2dbar:\\x31abc:\\x61\\+b:function:true'
}

fn test_runtime_regexp_escape_unicode_whitespace_and_surrogates() {
	source := 'var ws = String.fromCharCode(0x2028, 0x2029, 0xfeff, 0x00a0, 0x202f); var surrogates = RegExp.escape(String.fromCharCode(0xd800)) + RegExp.escape(String.fromCharCode(0xdbff)) + RegExp.escape(String.fromCharCode(0xdc00)) + RegExp.escape(String.fromCharCode(0xdfff)); RegExp.escape(ws) + ":" + surrogates;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '\\u2028\\u2029\\ufeff\\xa0\\u202f:\\ud800\\udbff\\udc00\\udfff'
}

fn test_runtime_regexp_escape_rejects_non_strings() {
	source := 'var caught = 0; try { RegExp.escape(1); } catch (e) { caught += e.name === "TypeError" ? 1 : 10; } try { RegExp.escape(); } catch (e) { caught += e.name === "TypeError" ? 1 : 10; } caught + ":" + RegExp.escape("ok");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:\\x6fk'
}

fn test_runtime_regexp_escape_cross_realm_static() {
	source := 'var other = $262.createRealm().global; typeof other.RegExp.escape + ":" + other.RegExp.escape("a-b");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:\\x61\\x2db'
}

fn test_runtime_regexp_unicode_and_sticky_flags() {
	result := run('var u = /./u; var ordered = new RegExp("x", "yu"); var r = /a/y; var miss = r.exec("ba") === null; var primed = /a/y; primed.exec("a"); var hit = primed.exec("ba"); u.test("x") + ":" + u.unicode + ":" + u.flags + ":" + ordered.flags + ":" + miss + ":" + hit[0] + "@" + primed.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:u:uy:true:a@2'
}

fn test_runtime_regexp_unicode_and_hex_escape_sequences() {
	assert regexp_pcre_unicode_escapes('\\u0066') == 'f'
	assert regexp_pcre_unicode_escapes('[\\u0066]') == '[f]'
	assert regexp_pcre_unicode_escapes('\\u002e') == '\\.'
	re := compile_regexp(regexp_value('\\u0066', '')) or { panic(err.msg()) }
	compiled_match := re.find('f') or { panic('missing compiled unicode escape match') }
	assert compiled_match.start == 0
	source := '(/\\u0066/.test("f")) + ":" + (/[\\u0066]/.test("f")) + ":" + (/\\x66/.test("f")) + ":" + (/[\\u0009\\u000B\\u000C\\u0020\\u00A0\\uFEFF]/.test(" ")) + ":" + (/\\u002e/.test(".") && !/\\u002e/.test("x")) + ":" + (/[\\u002d]/.test("-")) + ":" + (/\\uD800[\\uDC00-\\uDC0B]/.test("[") === false);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true:true:true:true'
}

fn test_runtime_regexp_unicode_sets_flag_seed() {
	result := run('var v = /a/v; var ordered = new RegExp("x", "yv"); v.test("a") + ":" + v.unicodeSets + ":" + v.unicode + ":" + v.flags + ":" + ordered.flags;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false:v:vy'
}

fn test_runtime_regexp_modifiers_scope_basic_flags() {
	source := 'var scoped = /(?i:a)b/.test("Ab"); var disabled = /(?-i:a)/i.test("A"); var source = /(?i:a)b/.source; scoped + ":" + disabled + ":" + source;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:(?i:a)b'
}
