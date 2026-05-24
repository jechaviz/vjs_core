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
