module veloscript_core

fn test_runtime_reflect_has_get_and_own_keys() {
	result := run('var proto = {p: 3}; var obj = Object.create(proto); Object.defineProperty(obj, "h", {value: 7}); obj.a = 1; Reflect.has(obj, "p") + ":" + Reflect.get(obj, "p") + ":" + Reflect.ownKeys(obj).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:3:a-h'
}

fn test_runtime_reflect_get_own_property_descriptor() {
	result := run('var s = Symbol("s"); var obj = {}; Object.defineProperty(obj, "hidden", {value: 7}); obj[s] = 3; var d = Reflect.getOwnPropertyDescriptor(obj, "hidden"); var sd = Reflect.getOwnPropertyDescriptor(obj, s); d.value + ":" + d.enumerable + ":" + sd.value + ":" + sd.enumerable + ":" + Reflect.getOwnPropertyDescriptor(obj, "missing");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:false:3:true:undefined'
}

fn test_runtime_reflect_own_keys_orders_array_index_names_numerically() {
	result := run('var obj = {}; obj[10] = "ten"; obj[2] = "two"; obj[1] = "one"; obj.a = "a"; Object.defineProperty(obj, "3", {value: "hidden"}); Object.keys(obj).join("-") + ":" + Reflect.ownKeys(obj).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-10-a:1-2-3-10-a'
}

fn test_runtime_reflect_own_keys_keeps_uint32_max_as_named_property() {
	source := 'var obj = {}; obj[4294967294] = "max"; obj[2] = "two"; obj[4294967295] = "named"; obj.a = "a"; Object.keys(obj).join("-") + ":" + Reflect.ownKeys(obj).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-4294967294-4294967295-a:2-4294967294-4294967295-a'
}

fn test_runtime_reflect_own_keys_preserves_order_after_delete_and_append() {
	result := run('var obj = {a: 1, b: 2, c: 3}; delete obj.b; obj.d = 4; Reflect.ownKeys(obj).join("-") + ":" + Object.keys(obj).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-c-d:a-c-d'
}

fn test_runtime_reflect_own_keys_large_objects_deduplicate_descriptor_keys() {
	source := 'var obj = {}; for (var i = 0; i < 21; i++) obj["k" + i] = i; Object.defineProperty(obj, "k5", { get: function() { return 50; }, enumerable: true, configurable: true }); Object.defineProperty(obj, "tail", { get: function() { return 1; }, enumerable: true, configurable: true }); var keys = Reflect.ownKeys(obj); var dup = false; for (var a = 0; a < keys.length; a++) { for (var b = a + 1; b < keys.length; b++) { if (keys[a] === keys[b]) dup = true; } } keys.length + ":" + keys[0] + ":" + keys.includes("k5") + ":" + keys[21] + ":" + dup;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '22:k0:true:tail:false'
}

fn test_runtime_reflect_has_uses_to_property_key() {
	source := 'var calls = []; var key = { toString: function(){ calls.push("key"); return "ready"; } }; var s = Symbol("s"); var target = {ready: 1}; target[s] = 2; var proxy = new Proxy(target, { has: function(t, k) { calls.push(k === s ? "symbol" : k); return Reflect.has(t, k); } }); Reflect.has(target, key) + ":" + Reflect.has(proxy, s) + ":" + calls.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:key,symbol'
}

fn test_runtime_reflect_apply_supports_native_functions() {
	result := run('Reflect.apply(Math.max, null, [2, 5, 3]) + ":" + globalThis.Reflect.apply(Number.parseInt, null, ["42px"]);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5:42'
}

fn test_runtime_reflect_apply_supports_user_functions_and_this_arg() {
	result := run('function add(x) { return this.base + x; } Reflect.apply(add, {base: 4}, [3]);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '7'
}

fn test_runtime_reflect_apply_supports_array_like_arguments_seed() {
	result := run('function join(a, b) { return this.prefix + a + b; } var args = {length: 2}; args[0] = "x"; args[1] = "y"; Reflect.apply(join, {prefix: ">"}, args);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '>xy'
}

fn test_runtime_reflect_construct_supports_user_functions_and_new_target() {
	result := run('function Box(x, y) { this.total = x + y; } function Other() {} var b = Reflect.construct(Box, [2, 5]); var o = Reflect.construct(Box, [3, 4], Other); b.total + ":" + (b instanceof Box) + ":" + o.total + ":" + (o instanceof Other) + ":" + (o instanceof Box);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:true:7:true:false'
}

fn test_runtime_new_target_meta_property_tracks_call_mode() {
	result := run('function C() { this.same = new.target === C; } function F() { return new.target; } var c = new C(); c.same + ":" + F();',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:undefined'
}

fn test_runtime_reflect_construct_exposes_custom_new_target_meta_property() {
	result := run('function Box() { this.same = new.target === Other; } function Other() {} var o = Reflect.construct(Box, [], Other); o.same + ":" + (o instanceof Other) + ":" + (o instanceof Box);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_reflect_construct_supports_array_like_arguments_seed() {
	result := run('function Box(x, y) { this.total = x + y; } var args = {length: 2}; args[0] = 4; args[1] = 6; var b = Reflect.construct(Box, args); b.total + ":" + (b instanceof Box);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '10:true'
}

fn test_runtime_reflect_construct_supports_existing_native_constructors() {
	result := run('var a = Reflect.construct(Array, [2]); var e = Reflect.construct(Error, ["bad"]); a.length + ":" + e.message + ":" + (e instanceof Error);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:bad:true'
}

fn test_runtime_reflect_construct_collections_consume_custom_iterables() {
	source := 'var setIterable = { [Symbol.iterator]: function(){ var i = 0; return { next: function(){ i++; return i > 3 ? {done: true} : {done: false, value: i % 2}; } }; } }; var mapIterable = { [Symbol.iterator]: function(){ var i = 0; return { next: function(){ i++; return i > 2 ? {done: true} : {done: false, value: {0: "k" + i, 1: i}}; } }; } }; var s = Reflect.construct(Set, [setIterable]); var m = Reflect.construct(Map, [mapIterable]); Array.from(s).join("-") + ":" + m.get("k1") + ":" + m.get("k2") + ":" + m.size;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1-0:1:2:2'
}

fn test_runtime_reflect_construct_weak_collections_consume_iterables() {
	source := 'var key = {}; var ws = Reflect.construct(WeakSet, [[key]]); var wm = Reflect.construct(WeakMap, [[{0: key, 1: 9}]]); ws.has(key) + ":" + wm.get(key);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:9'
}

fn test_runtime_reflect_construct_error_messages_use_to_string() {
	source := 'var calls = 0; var message = { toString: function() { calls++; return "ok"; } }; var e = Reflect.construct(Error, [message]); var a = Reflect.construct(AggregateError, [[], message]); var caught = ""; try { Reflect.construct(Error, [Symbol("x")]); } catch (err) { caught = err.name; } e.message + ":" + a.message + ":" + calls + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ok:ok:2:TypeError'
}

fn test_runtime_reflect_construct_requires_array_arguments_list() {
	result := run('function Box() {} var caught = ""; try { Reflect.construct(Box, "bad"); } catch(e) { caught = e.name + ":" + (e instanceof TypeError); } caught;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:true'
}

fn test_runtime_reflect_define_delete_extensible_and_set_seed() {
	result := run('var o = {}; var defined = Reflect.defineProperty(o, "hidden", {value: 7}); var d = Reflect.getOwnPropertyDescriptor(o, "hidden"); var canDeleteHidden = Reflect.deleteProperty(o, "hidden"); var canDeleteMissing = Reflect.deleteProperty(o, "missing"); var extBefore = Reflect.isExtensible(o); var prevented = Reflect.preventExtensions(o); var extAfter = Reflect.isExtensible(Object.preventExtensions(o)); var setExisting = Reflect.set(o, "hidden", 8); var setNew = Reflect.set(o, "newKey", 1); defined + ":" + d.value + ":" + d.enumerable + ":" + canDeleteHidden + ":" + canDeleteMissing + ":" + extBefore + ":" + prevented + ":" + extAfter + ":" + setExisting + ":" + setNew;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:7:false:false:true:true:true:false:false:false'
}

fn test_runtime_reflect_get_and_set_prototype_of_seed() {
	result := run('var proto = {p: 4}; var o = {}; var set = Reflect.setPrototypeOf(o, proto); var got = Reflect.getPrototypeOf(o); var inherited = o.p; var nullSet = Reflect.setPrototypeOf(o, null); set + ":" + got.p + ":" + inherited + ":" + nullSet + ":" + (Reflect.getPrototypeOf(o) === null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:4:4:true:true'
}

fn test_runtime_reflect_static_methods_are_hidden_and_detachable() {
	result := run('var has = Reflect.has; var get = window.Reflect.get; Object.keys(Reflect).length + ":" + Object.getOwnPropertyNames(globalThis.Reflect).includes("construct") + ":" + Object.getOwnPropertyNames(Reflect).includes("getPrototypeOf") + ":" + Object.getOwnPropertyNames(Reflect).includes("setPrototypeOf") + ":" + has({a: 1}, "a") + ":" + get([1, 2], "length");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:true:true:true:true:2'
}
