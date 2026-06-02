module veloscript_core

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

fn test_runtime_string_search_and_compare_use_to_string() {
	source := 'var calls = []; var needle = { toString: function(){ calls.push("needle"); return "ba"; } }; var pos = { valueOf: function(){ calls.push("pos"); return 2; } }; var other = { toString: function(){ calls.push("other"); return "abc"; } }; var a = "ababa".indexOf(needle, pos); var b = "ababa".lastIndexOf(needle, pos); var c = "abc".localeCompare(other); var names = []; for (var check of [function(){ "abc".indexOf(Symbol("x")); }, function(){ "abc".lastIndexOf(Symbol("x")); }, function(){ "abc".localeCompare(Symbol("x")); }]) { try { check(); } catch (e) { names.push(e.name); } } a + ":" + b + ":" + c + ":" + calls.join(",") + ":" + names.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:1:0:needle,pos,needle,pos,other:TypeError,TypeError,TypeError'
}

fn test_runtime_string_search_methods_reject_regexp_search_values() {
	source := 'var names = []; for (var method of ["includes", "startsWith", "endsWith"]) { try { "abc"[method](/a/); } catch (e) { names.push(e.name); } } var r = /a/; r[Symbol.match] = false; var allowed = "abc".includes(r); var matcher = { toString: function(){ return "a"; } }; matcher[Symbol.match] = true; var objectName = ""; try { "abc".startsWith(matcher); } catch (e) { objectName = e.name; } names.join(",") + ":" + allowed + ":" + objectName;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError,TypeError,TypeError:false:TypeError'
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
