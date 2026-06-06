module veloscript_core

fn test_runtime_proxy_get_has_and_own_keys_traps() {
	source := 'var target = {a: 1, b: 2}; var p = new Proxy(target, {get: (t, k) => k === "virtual" ? 9 : Reflect.get(t, k), has: (t, k) => k === "virtual" || Reflect.has(t, k), ownKeys: t => ["b", "a"]}); p.a + ":" + p.virtual + ":" + ("virtual" in p) + ":" + Reflect.has(p, "a") + ":" + Reflect.ownKeys(p).join("-") + ":" + Object.keys(p).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:9:true:true:b-a:b-a'
}

fn test_runtime_proxy_identity_aliases_and_callability() {
	source := 'var target = {}; var p = new Proxy(target, {}); var same = p; var q = new Proxy(target, {}); var r = Reflect.construct(Proxy, [target, {}]); var s = Reflect.construct(Proxy, [target, {}]); var direct = ""; try { Proxy(target, {}); } catch (e) { direct = e.name; } p.x = 3; [p === same, p === q, Object.is(p, same), Object.is(p, q), r === s, same.x, p === same, direct].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:true:false:false:3:true:TypeError'
}

fn test_runtime_proxy_set_trap_for_assignment_and_reflect_set() {
	source := 'var out = ""; var p = new Proxy({}, {set: (t, k, v) => { out = k + v; return true; }}); p.x = 7; out + ":" + Reflect.set(p, "y", 8);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'x7:true'
}

fn test_runtime_proxy_global_is_readable_non_enumerable() {
	result := run('typeof Proxy + ":" + Object.keys(globalThis).includes("Proxy") + ":" + Object.getOwnPropertyNames(globalThis).includes("Proxy");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:false:true'
}

fn test_runtime_proxy_reflect_construct() {
	result := run('var p = Reflect.construct(Proxy, [{x: 4}, {get: (t, k) => Reflect.get(t, k) + 1}]); p.x;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_proxy_descriptor_and_mutation_traps() {
	source := 'var log = ""; var p = new Proxy({a: 1}, {getOwnPropertyDescriptor: (t, k) => ({value: k + "!", enumerable: true}), defineProperty: (t, k, d) => { log += "d" + k + d.value; return true; }, deleteProperty: (t, k) => { log += ":x" + k; return true; }}); var desc = Object.getOwnPropertyDescriptor(p, "a"); var defined = Reflect.defineProperty(p, "b", {value: 2}); var deleted = Reflect.deleteProperty(p, "c"); desc.value + ":" + desc.enumerable + ":" + defined + ":" + deleted + ":" + log;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a!:true:true:true:db2:xc'
}

fn test_runtime_array_is_array_observes_proxy_target_and_revocation() {
	source := 'var proxy = new Proxy([], {}); var rec = Proxy.revocable([], {}); var before = Array.isArray(proxy); rec.revoke(); var caught = ""; try { Array.isArray(rec.proxy); } catch (e) { caught = e.name; } before + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:TypeError'
}

fn test_runtime_callable_proxy_forwards_to_target_without_apply_trap() {
	result := run('var p = new Proxy(function(x) { return x + 1; }, {}); p(4);', empty_dom(),
		strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5'
}

fn test_runtime_callable_proxy_uses_apply_trap() {
	source := 'var seen = ""; var p = new Proxy(function() { return 1; }, { apply: function(t, thisArg, args) { seen = String(thisArg) + ":" + args[0] + ":" + args[1]; return 9; } }); p(2, 3) + ":" + seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9:undefined:2:3'
}
