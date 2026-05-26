module veloscript_core

fn test_runtime_array_to_spliced_returns_copy() {
	result := run('var a = [1, 2, 3, 4]; var b = a.toSpliced(1, 2, "x", "y"); var c = a.toSpliced(1); var d = ["a", "b", "c"].toSpliced(-1, 1, "z"); a.join("-") + ":" + b.join("-") + ":" + c.join("-") + ":" + d.join("");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-4:1-x-y-4:1:abz'
}

fn test_runtime_array_with_returns_copy() {
	result := run('var a = ["a", "b", "c"]; var b = a.with(-1, "z"); a.join("") + ":" + b.join("");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'abc:abz'
}

fn test_runtime_array_reduce_right_and_last_index_of() {
	result := run('var a = ["a", "b", "a"]; a.reduceRight((out, x, i) => out + x + i, "") + ":" + a.lastIndexOf("a") + ":" + a.lastIndexOf("a", -2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a2b1a0:2:0'
}

fn test_runtime_array_reduce_empty_with_initial_value_returns_seed() {
	result := run('var calls = 0; var left = [].reduce((out, x) => { calls += 1; return x; }, "left"); var right = [].reduceRight((out, x) => { calls += 1; return x; }, "right"); left + ":" + right + ":" + calls;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'left:right:0'
}

fn test_runtime_array_copy_within_mutates_receiver() {
	result := run('var a = [1, 2, 3, 4]; var b = a.copyWithin(1, 2); a.join("-") + ":" + (a === b);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-3-4-4:true'
}

fn test_runtime_array_copy_within_literal_receiver_clamps_end() {
	source := '[0, 1, 2, 3].copyWithin(0, 1, 6).join("-") + ":" + [0, 1, 2, 3].copyWithin(0, 1, Infinity).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-3:1-2-3-3'
}

fn test_runtime_array_copy_within_detached_call_returns_updated_array() {
	source := 'Array.prototype.copyWithin.call([0, 1, 2, 3], 0, 1, 6).join("-") + ":" + Array.prototype.copyWithin.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-3:2'
}

fn test_runtime_array_copy_within_mutates_array_like_object() {
	source := 'var start = Number.MAX_SAFE_INTEGER - 3; var o = {0: 0, 1: 1, 2: 2, length: Number.MAX_SAFE_INTEGER}; o[start] = -3; o[start + 2] = -1; var r = Array.prototype.copyWithin.call(o, 0, start, start + 3); r[0] + ":" + (1 in r) + ":" + r[2] + ":" + o[0] + ":" + (1 in o) + ":" + o[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '-3:false:-1:-3:false:-1'
}

fn test_runtime_array_copy_within_proxy_delete_abrupt() {
	source := 'var caught = ""; var o = {"42": true, length: 43}; var p = new Proxy(o, { deleteProperty: function(t, prop) { if (prop === "42") throw new TypeError("boom"); } }); try { Array.prototype.copyWithin.call(p, 42, 0); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_copy_within_delete_non_configurable_abrupt() {
	source := 'var caught = ""; var o = {length: 43}; Object.defineProperty(o, "42", { configurable: false, writable: true }); try { Array.prototype.copyWithin.call(o, 42, 0); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError'
}

fn test_runtime_array_copy_within_same_index_observes_getter() {
	source := 'var caught = ""; var o = {length: 1}; Object.defineProperty(o, "0", { get: function() { throw new TypeError("boom"); } }); try { Array.prototype.copyWithin.call(o, 0, 0); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_modern_prototype_methods_are_detachable() {
	source := 'var p = Array.prototype; var names = ["at", "indexOf", "lastIndexOf", "keys", "values", "entries", "toReversed", "toSorted", "toSpliced", "with"]; var readable = names.every(n => typeof p[n] === "function"); var a = [3, 1, 2]; readable + ":" + p.toReversed.call(a).join("-") + ":" + p.toSorted.call(a).join("-") + ":" + p.with.call(a, 1, 9).join("-") + ":" + p.toSpliced.call(a, 1, 1, 8).join("-") + ":" + p.at.call(a, -1) + ":" + p.indexOf.call(a, 1) + ":" + p.lastIndexOf.call([1, 2, 1], 1) + ":" + p.keys.call(["x", "y"])[1] + ":" + p.values.call(["x", "y"])[0] + ":" + p.entries.call(["x"])[0][1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:2-1-3:1-2-3:3-9-2:3-8-2:2:1:2:1:x:x'
}
