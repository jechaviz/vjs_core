module veloscript_core

fn test_runtime_object_assign_values_and_entries() {
	result := run('var target = {a: 1}; var result = Object.assign(target, {b: 2}, {a: 3}); var entries = Object.entries(result).map(pair => pair[0] + pair[1]).join("-"); target.a + ":" + target.b + ":" + Object.values(result).join(",") + ":" + entries;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:2:3,2:a3-b2'
}

fn test_runtime_object_assign_uses_to_object_for_primitive_target() {
	source := 'var text = Object.assign("a"); var bool = Object.assign(true, {x: 1}); function id(value) { return value; } typeof text + ":" + text.valueOf() + ":" + typeof bool + ":" + bool.valueOf() + ":" + bool.x + ":" + Object.assign(true).valueOf() + ":" + id(bool.valueOf());'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'object:a:object:true:1:true:true'
}

fn test_runtime_object_assign_boolean_target_matches_test262_assert() {
	source := 'var result = Object.assign(true, {a: 1}); assert.sameValue(typeof result, "object", "Return value should be an object."); assert.sameValue(result.valueOf(), true, "Return value should be true."); "ok";'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_object_assign_nullish_target_throws_js_type_error() {
	source := 'var a = ""; try { Object.assign(null, {a: 1}); } catch (error) { a = error.name; } var b = ""; try { Object.assign(undefined, {a: 1}); } catch (error) { b = error.name; } a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_object_assign_string_target_readonly_index_throws() {
	source := 'var name = "none"; try { Object.assign("a", [1]); } catch (error) { name = error.name; } name;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_object_assign_array_target_preserves_identity() {
	source := 'var target = [7, 8, 9]; var result = Object.assign(target, [1]); var first = (result === target) + ":" + target.join(","); var sparse = []; sparse[2] = 3; result = Object.assign(target, sparse); var second = target.length + ":" + target[2]; result = Object.assign(target, {length: 1}); first + ":" + second + ":" + target.length + ":" + target[0] + ":" + (result === target);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1,8,9:3:3:1:1:true'
}

fn test_runtime_object_assign_getter_source_abrupt_completion() {
	source := 'var caught = ""; var source = { get attr() { throw new Test262Error(); } }; try { Object.assign({}, source); } catch (error) { caught = "caught"; } caught;'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'caught'
}

fn test_runtime_object_assign_source_string_keys_before_symbols() {
	source := 'var log = []; var sym1 = Symbol("x"); var sym2 = Symbol("y"); var source = {}; Object.defineProperty(source, sym1, { get: function() { log.push("get sym(x)"); }, enumerable: true, configurable: true }); Object.defineProperty(source, "a", { get: function() { log.push("get a"); }, enumerable: true, configurable: true }); Object.defineProperty(source, sym2, { get: function() { log.push("get sym(y)"); }, enumerable: true, configurable: true }); Object.defineProperty(source, "b", { get: function() { log.push("get b"); }, enumerable: true, configurable: true }); Object.assign({}, source); log.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'get a|get b|get sym(x)|get sym(y)'
}

fn test_runtime_object_assign_proxy_own_keys_preserve_array_target_order() {
	source := 'var target = [1, undefined, 0]; var source = new Proxy({ length: 0, 1: 9 }, { ownKeys: function() { return ["length", "1"]; } }); var result = Object.assign(target, source); result.length + ":" + result[0] + ":" + result[1] + ":" + (result === target);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:undefined:9:true'
}

fn test_runtime_object_assign_proxy_descriptor_receives_symbol_key() {
	source := 'var sym = Symbol(); var keys = []; var source = new Proxy({}, { getOwnPropertyDescriptor: function(target, key) { keys.push(key); }, ownKeys: function() { return [sym, "foo", "0"]; } }); Object.assign({}, source); (keys[0] === sym) + ":" + keys[1] + ":" + keys[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:foo:0'
}

fn test_parser_keeps_member_call_arguments_in_source_order() {
	program := parse('assert.sameValue(result.valueOf(), true, "message");') or {
		assert false, err.msg()
		return
	}
	call := program.stmts[0].value
	assert call.kind == .call
	assert call.args.len == 4
	assert call.args[1].kind == .call
	assert call.args[2].kind == .literal
	assert call.args[2].value == 'true'
	assert call.args[3].kind == .literal
	assert call.args[3].value == '__str__:message'
}

fn test_runtime_object_assign_uses_to_object_for_primitive_sources() {
	source := 'var target = {a: 1}; var symbol = Symbol("s"); var result = Object.assign(target, "1a2c3", {a: "c"}, undefined, {b: 6}, null, 125, true, symbol, {a: 5}); Object.getOwnPropertyNames(result).length + ":" + result.a + ":" + result[0] + ":" + result[1] + ":" + result[2] + ":" + result[3] + ":" + result[4] + ":" + result.b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '7:5:1:a:2:c:3:6'
}

fn test_runtime_array_from_and_of() {
	result := run('Array.from("ab").join("-") + ":" + Array.from([1, 2]).join("-") + ":" + Array.of(1, "x", true).join("|");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:1-2:1|x|true'
}

fn test_runtime_string_modern_helpers() {
	result := run('"  VeloScript  ".trim().toLowerCase() + ":" + "veloscript".includes("script") + ":" + "veloscript".startsWith("velo") + ":" + "veloscript".endsWith("script") + ":" + "a,b,c".split(",").join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'veloscript:true:true:true:a-b-c'
}

fn test_runtime_array_iteration_predicate_helpers() {
	result := run('var a = [1, 2, 3, 4]; a.some(x => x > 3) + ":" + a.every(x => x > 0) + ":" + a.find(x => x > 2) + ":" + a.findIndex(x => x === 3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:3:2'
}

fn test_runtime_array_flat_flattens_one_level() {
	result := run('[1, [2, 3], 4].flat().join("-");', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-4'
}

fn test_runtime_array_concat_reverse_and_fill() {
	result := run('var a = [1, 2]; var b = a.concat([3, 4], 5); b.reverse(); var c = [0, 0, 0, 0]; c.fill(7, 1, 3); a.join("-") + ":" + b.join("-") + ":" + c.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2:5-4-3-2-1:0-7-7-0'
}
