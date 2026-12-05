module vjs_core

fn test_runtime_map_prototype_read_methods_are_detachable() {
	source := 'var p = Map.prototype; var m = new Map([["a", 1], ["b", 2]]); var seen = ""; p.forEach.call(m, function (value, key) { seen += key + value; }); typeof p.get + ":" + typeof p.entries + ":" + p.get.call(m, "b") + ":" + p.has.call(m, "a") + ":" + Array.from(p.keys.call(m)).join("-") + ":" + Array.from(p.values.call(m)).join("-") + ":" + Array.from(p.entries.call(m))[1][0] + ":" + seen + ":" + Object.getOwnPropertyDescriptor(p, "size").get.call(m);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:2:true:a-b:1-2:b:a1b2:2'
}

fn test_runtime_set_prototype_read_methods_are_detachable() {
	source := 'var p = Set.prototype; var s = new Set(["a", "b"]); var seen = ""; p.forEach.call(s, function (value, key) { seen += key + value; }); typeof p.has + ":" + typeof p.entries + ":" + p.has.call(s, "b") + ":" + Array.from(p.values.call(s)).join("-") + ":" + Array.from(p.entries.call(s))[0].join("") + ":" + seen + ":" + Object.getOwnPropertyDescriptor(p, "size").get.call(s);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:true:a-b:aa:aabb:2'
}
