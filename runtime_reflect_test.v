module veloscript_core

fn test_runtime_reflect_has_get_and_own_keys() {
	result := run('var proto = {p: 3}; var obj = Object.create(proto); Object.defineProperty(obj, "h", {value: 7}); obj.a = 1; Reflect.has(obj, "p") + ":" + Reflect.get(obj, "p") + ":" + Reflect.ownKeys(obj).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:3:a-h'
}

fn test_runtime_reflect_apply_supports_native_functions() {
	result := run('Reflect.apply(Math.max, null, [2, 5, 3]) + ":" + globalThis.Reflect.apply(Number.parseInt, null, ["42px"]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:42'
}

fn test_runtime_reflect_apply_supports_user_functions_and_this_arg() {
	result := run('function add(x) { return this.base + x; } Reflect.apply(add, {base: 4}, [3]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_reflect_static_methods_are_hidden_and_detachable() {
	result := run('var has = Reflect.has; var get = window.Reflect.get; Object.keys(Reflect).length + ":" + Object.getOwnPropertyNames(globalThis.Reflect).includes("apply") + ":" + has({a: 1}, "a") + ":" + get([1, 2], "length");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:true:true:2'
}
