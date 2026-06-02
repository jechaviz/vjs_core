module veloscript_core

fn test_runtime_json_parse_reviver_receives_source_for_primitives() {
	source := r'var seen = []; var result = JSON.parse("{\"big\":12345678901234567890,\"text\":\"\\u0061\",\"arr\":[true,null]}", function(key, value, context) { if (context) seen.push(key + "=" + context.source); return value; }); result.text + ":" + seen.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:big=12345678901234567890|text="\\u0061"|0=true|1=null'
}

fn test_runtime_json_parse_reviver_walks_children_before_parents_and_deletes() {
	source := r'var order = []; var result = JSON.parse("{\"a\":1,\"drop\":2,\"nested\":{\"b\":3}}", function(key, value, context) { order.push(key); if (key === "drop") return undefined; if (key === "b") return value + 4; return value; }); result.a + ":" + result.nested.b + ":" + ("drop" in result) + ":" + order.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:7:false:a,drop,b,nested,'
}

fn test_runtime_json_parse_reviver_context_is_omitted_for_objects_and_arrays() {
	source := r'var contexts = []; JSON.parse("[{\"x\":1}]", function(key, value, context) { contexts.push(key + ":" + (context === undefined)); return value; }); contexts.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'x:false|0:true|:true'
}
