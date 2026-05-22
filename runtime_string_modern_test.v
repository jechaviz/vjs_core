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

fn test_runtime_string_replace_all() {
	result := run('"a-b-a".replaceAll("a", "x");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'x-b-x'
}

fn test_runtime_string_replace_all_supports_callable_replacements_seed() {
	result := run('var literal = "aba".replaceAll("a", (m, offset, input) => m + offset + input.length); var regex = "a1 b2".replaceAll(/([a-z])([0-9])/g, function (m, l, d, offset, input) { return d + l + offset + input.length; }); literal + ":" + regex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a03ba23:1a05 2b35'
}

fn test_runtime_string_substring_swaps_and_clamps_indexes() {
	result := run('"veloscript".substring(4, 0) + ":" + "veloscript".substring(-4, 4) + ":" + "veloscript".substring(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo:velo:script'
}

fn test_runtime_string_substr_start_and_omitted_length_coercion() {
	source := '"veloscript".substr(4) + ":" + "veloscript".substr(-6, 4) + ":" + "veloscript".substr(-100, 4) + ":" + "abcdef".substr(2, undefined) + ":" + "abcdef".substr(undefined, 2);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'script:scri:velo:cdef:ab'
}

fn test_runtime_string_substr_length_and_infinity_coercion() {
	source := '("abcdef".substr(2, NaN) === "") + ":" + ("abcdef".substr(2, 0) === "") + ":" + ("abcdef".substr(2, -1) === "") + ":" + "abcdef".substr(2, Infinity) + ":" + ("abcdef".substr(Infinity, 1) === "") + ":" + "abcdef".substr(-Infinity, 3);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:cdef:true:abc'
}

fn test_runtime_string_substr_utf16_and_abrupt_coercion() {
	source := 'var pair = "\\ud834\\udf06"; var count = 0; var start = { valueOf: function(){ throw new TypeError("start"); } }; var len = { valueOf: function(){ count += 1; return 1; } }; var caught = ""; try { "".substr(start, len); } catch (e) { caught = e.name; } (pair.substr(1) === "\\udf06") + ":" + (pair.substr(0, 1) === "\\ud834") + ":" + caught + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:TypeError:0'
}

fn test_runtime_string_prototype_annex_b_metadata() {
	source := 'var sd = Object.getOwnPropertyDescriptor(String.prototype, "substr"); var ld = Object.getOwnPropertyDescriptor(String.prototype.substr, "length"); var nd = Object.getOwnPropertyDescriptor(String.prototype.substr, "name"); var tl = Object.getOwnPropertyDescriptor(String.prototype, "trimLeft"); var tr = Object.getOwnPropertyDescriptor(String.prototype, "trimRight"); typeof String.prototype.substr + ":" + sd.enumerable + ":" + sd.writable + ":" + sd.configurable + ":" + ld.value + ":" + ld.writable + ":" + nd.value + ":" + nd.writable + ":" + (String.prototype.trimLeft === String.prototype.trimStart) + ":" + (String.prototype.trimRight === String.prototype.trimEnd) + ":" + tl.writable + ":" + tr.writable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:false:true:true:2:false:substr:false:true:true:true:true'
}

fn test_runtime_test262_native_assert_same_value_seed() {
	source := '$262.nativeAssert(true); $262.nativeAssert.sameValue(NaN, NaN); var caught = ""; try { $262.nativeAssert.notSameValue(1, 1); } catch (e) { caught = e.name; } $262.nativeAssert.isSameValue(-0, 0) + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:Test262Error'
}

fn test_runtime_test262_native_string_substr_reference() {
	source := '$262.nativeStringSubstr("abcdef", -4, 2) + ":" + ($262.nativeStringSubstr("\\ud834\\udf06", 1, 1) === "\\udf06") + ":" + ($262.nativeStringSubstr("abc", Infinity, 1) === "") + ":" + ($262.nativeStringSubstr("abc", 1, NaN) === "");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'cd:true:true:true'
}

fn test_runtime_string_locale_compare_seed() {
	result := run('"abc".localeCompare("abc") + ":" + ("abc".localeCompare("abd") < 0) + ":" + ("abd".localeCompare("abc") > 0) + ":" + ("ab".localeCompare("abc") < 0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:true:true:true'
}

fn test_runtime_string_trim_start_and_end_aliases() {
	result := run('"  velo  ".trimStart() + ":" + "  velo  ".trimEnd() + ":" + "\\t ok \\n".trimLeft().trimRight();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo  :  velo:ok'
}

fn test_runtime_string_trim_start_and_end_cover_ecmascript_whitespace() {
	source := 'var ws = String.fromCodePoint(11) + String.fromCodePoint(12) + String.fromCodePoint(160) + String.fromCodePoint(65279); ((ws + "ok" + ws).trimStart() === "ok" + ws) + ":" + ((ws + "ok" + ws).trimEnd() === ws + "ok");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_string_match_search_replace_regexp() {
	result := run('var m = "veloscript".match(/v(elo)/); m[0] + ":" + m[1] + ":" + "veloscript".search(/script/) + ":" + "veloscript".replace(/velo/, "java");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo:elo:4:javascript'
}

fn test_runtime_string_match_and_replace_global_regexp() {
	result := run('var m = "ababa".match(/a./g); m.length + ":" + m[0] + ":" + m[1] + ":" + ("ababa".match(/z/g) === null) + ":" + "ababa".replace(/a/g, "x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:ab:ab:true:xbxbx'
}

fn test_runtime_string_match_search_replace_literals() {
	result := run('"abcabc".match("bc")[0] + ":" + "abcabc".search("ca") + ":" + "abcabc".replace("bc", "xx");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bc:2:axxabc'
}

fn test_runtime_string_last_index_of() {
	result := run('"ababa".lastIndexOf("ba") + ":" + "ababa".lastIndexOf("ba", 2) + ":" + "ababa".lastIndexOf("z");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:1:-1'
}

fn test_runtime_string_search_offsets_coerce_like_ecmascript() {
	source := '"ababa".indexOf("ba", -2) + ":" + "ababa".indexOf("a", NaN) + ":" + "ababa".indexOf("a", Infinity) + ":" + "ababa".includes("b", -1) + ":" + "ababa".startsWith("ab", NaN) + ":" + "ababa".startsWith("ba", 1.8) + ":" + "ababa".endsWith("ba", undefined) + ":" + "ababa".endsWith("ba", Infinity) + ":" + "ababa".endsWith("ab", -1);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:0:-1:true:true:true:true:true:false'
}

fn test_runtime_string_last_index_of_position_coercion() {
	source := '"ababa".lastIndexOf("ba", undefined) + ":" + "ababa".lastIndexOf("ba", NaN) + ":" + "ababa".lastIndexOf("ba", Infinity) + ":" + "ababa".lastIndexOf("ba", -1) + ":" + "ababa".lastIndexOf("ba", 2.8);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:3:3:-1:1'
}

fn test_runtime_string_slice_offsets_coerce_like_ecmascript() {
	source := '"ababa".slice(-4, -1) + ":" + "ababa".slice(NaN, 2) + ":" + "ababa".slice(2, Infinity) + ":" + "ababa".slice(-Infinity, Infinity) + ":" + "ababa".slice(4, 1);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bab:ab:aba:ababa:'
}

fn test_runtime_string_concat_value_of_and_to_string() {
	result := run('"velo".concat("script", 1) + ":" + "x".valueOf() + ":" + "y".toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'veloscript1:x:y'
}

fn test_runtime_string_split_limit_empty_and_undefined_separator() {
	result := run('"a,b,c".split(",", 2).join("-") + ":" + "abc".split("", 2).join("-") + ":" + "abc".split(undefined).join("-") + ":" + "abc".split("b", 0).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:a-b:abc:0'
}

fn test_runtime_string_symbol_methods_call_custom_matchers() {
	source := 'var x = $262.IsHTMLDDA; var gets = 0; Object.defineProperty(x, Symbol.match, {get: function(){ gets += 1; return x; }}); var m = "".match(x); Object.defineProperty(x, Symbol.split, {get: function(){ gets += 1; return x; }}); var s = "".split(x); Object.defineProperty(x, Symbol.replace, {get: function(){ gets += 1; return x; }}); var r = "".replace(x, ""); Object.defineProperty(x, Symbol.search, {get: function(){ gets += 1; return x; }}); var q = "".search(x); (m === null) + ":" + (s === null) + ":" + (r === null) + ":" + (q === null) + ":" + gets;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:true:4'
}

fn test_runtime_string_well_formed_seed() {
	result := run('"velo".isWellFormed() + ":" + ("velo".toWellFormed() === "velo");', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_string_locale_case_aliases_seed() {
	result := run('"Velo".toLocaleLowerCase() + ":" + "velo".toLocaleUpperCase() + ":" + "MiXeD".toLocaleLowerCase("en-US") + ":" + "MiXeD".toLocaleUpperCase(undefined);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'velo:VELO:mixed:MIXED'
}
