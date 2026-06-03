module veloscript_core

fn test_runtime_string_split_limit_empty_and_undefined_separator() {
	result := run('"a,b,c".split(",", 2).join("-") + ":" + "abc".split("", 2).join("-") + ":" + "abc".split(undefined).join("-") + ":" + "abc".split("b", 0).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:a-b:abc:0'
}

fn test_runtime_string_split_limit_uses_to_uint32() {
	source := 'var calls = 0; var limit = { valueOf: function() { calls++; return 2; } }; var symbol = ""; try { "a,b".split(",", Symbol("limit")); } catch (e) { symbol = e.name; } var bigint = ""; try { "a,b".split(",", 1n); } catch (e) { bigint = e.name; } "a,b,c".split(",", limit).join("-") + ":" + "a,b".split(",", Infinity).length + ":" + "a,b".split(",", -1).join("-") + ":" + calls + ":" + symbol + ":" + bigint;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a-b:0:a-b:1:TypeError:TypeError'
}

fn test_runtime_string_split_fast_scan_preserves_edge_parts() {
	source := '"a,".split(",").join("|") + ":" + "abc".split("z").join("|") + ":" + "".split(",").length + ":" + "".split("").length + ":" + "aaaa".split("aa").length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'a|:abc:1:0:3'
}

fn test_runtime_string_symbol_methods_call_custom_matchers() {
	source := 'var x = $262.IsHTMLDDA; var gets = 0; Object.defineProperty(x, Symbol.match, {get: function(){ gets += 1; return x; }}); var m = "".match(x); Object.defineProperty(x, Symbol.split, {get: function(){ gets += 1; return x; }}); var s = "".split(x); Object.defineProperty(x, Symbol.replace, {get: function(){ gets += 1; return x; }}); var r = "".replace(x, ""); Object.defineProperty(x, Symbol.search, {get: function(){ gets += 1; return x; }}); var q = "".search(x); (m === null) + ":" + (s === null) + ":" + (r === null) + ":" + (q === null) + ":" + gets;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:4'
}

fn test_runtime_string_well_formed_seed() {
	result := run('var high = String.fromCharCode(0xd800); var low = String.fromCharCode(0xdc00); var pair = String.fromCharCode(0xd83d, 0xde00); "velo".isWellFormed() + ":" + ("velo".toWellFormed() === "velo") + ":" + pair.isWellFormed() + ":" + high.isWellFormed() + ":" + low.isWellFormed() + ":" + high.toWellFormed().charCodeAt(0) + ":" + ("a" + low + "b").toWellFormed().charCodeAt(1);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:false:false:65533:65533'
}

fn test_runtime_string_locale_case_aliases_seed() {
	result := run('"Velo".toLocaleLowerCase() + ":" + "velo".toLocaleUpperCase() + ":" + "MiXeD".toLocaleLowerCase("en-US") + ":" + "MiXeD".toLocaleUpperCase(undefined);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo:VELO:mixed:MIXED'
}
