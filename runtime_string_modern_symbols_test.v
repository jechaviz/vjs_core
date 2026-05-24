module veloscript_core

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
