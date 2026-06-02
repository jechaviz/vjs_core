module veloscript_core

fn test_runtime_string_index_of_and_slice() {
	result := run('"veloscript".indexOf("script") + ":" + "veloscript".slice(4, 10);', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '4:script'
}

fn test_runtime_in_operator_checks_objects_and_arrays() {
	result := run('var o = {ready: true}; var a = ["x"]; ("ready" in o) + ":" + ("missing" in o) + ":" + (0 in a) + ":" + ("length" in a);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:true:true'
}

fn test_runtime_in_operator_uses_to_property_key_for_symbols_and_proxies() {
	source := 'var s = Symbol("s"); var target = {ready: 1}; target[s] = 2; var calls = []; var key = { toString: function(){ calls.push("key"); return "ready"; } }; var proxy = new Proxy(target, { has: function(t, k) { calls.push(k === s ? "symbol" : k); return Reflect.has(t, k); } }); (s in target) + ":" + (s in proxy) + ":" + (key in proxy) + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:symbol,key,ready'
}

fn test_runtime_switch_matches_breaks_and_falls_through() {
	result := run('var out = ""; var x = 2; switch (x) { case 1: out = "one"; break; case 2: out += "two"; case 3: out += "-three"; break; default: out = "default"; } out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'two-three'
}

fn test_runtime_switch_uses_default_when_no_case_matches() {
	result := run('var out = ""; switch ("z") { case "a": out = "a"; break; default: out = "fallback"; } out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'fallback'
}

fn test_runtime_for_in_iterates_object_and_array_keys() {
	result := run('var out = ""; var o = {b: 2, a: 1}; for (var k in o) { out += k; } var indexes = ""; for (var i in [4, 5]) { indexes += i; } out + ":" + indexes;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ba:01'
}

fn test_runtime_for_of_iterates_array_values_and_string_chars() {
	result := run('var sum = 0; for (var x of [1, 2, 3]) { if (x === 2) { continue; } sum += x; } var s = ""; for (var ch of "ab") { s += ch; } sum + ":" + s;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:ab'
}

fn test_runtime_for_of_break_closes_custom_iterator() {
	source := 'var calls = 0; var iter = {[Symbol.iterator]() { return this; }, next() { return {value: 1}; }, return() { calls += 1; return {}; }}; for (var x of iter) { break; } calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1'
}

fn test_runtime_for_of_iterator_close_requires_object_result() {
	source := 'var iter = {[Symbol.iterator]() { return this; }, next() { return {value: 1}; }, return: $262.IsHTMLDDA}; var caught = ""; try { for (var x of iter) { break; } } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_arrow_functions_support_expression_and_block_bodies() {
	result := run('var add = (a, b) => a + b; var inc = x => { return x + 1; }; add(2, 3) + ":" + inc(4) + ":" + (() => "ok")();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:5:ok'
}
