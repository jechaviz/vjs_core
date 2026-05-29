module veloscript_core

fn test_runtime_weakmap_seed_set_get_has_delete() {
	result := run('var key = {}; var wm = new WeakMap(); wm.set(key, 3); wm.get(key) + ":" + wm.has(key) + ":" + wm.delete(key) + ":" + wm.has(key) + ":" + wm.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:true:true:false:undefined'
}

fn test_runtime_weakset_seed_add_has_delete() {
	result := run('var key = {}; var ws = new WeakSet(); ws.add(key); ws.has(key) + ":" + ws.delete(key) + ":" + ws.has(key) + ":" + ws.size;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false:undefined'
}

fn test_runtime_weak_collections_reject_primitive_keys() {
	result := run('new WeakMap().set("x", 1);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('key must be an object')
}

fn test_runtime_weak_collections_reject_primitive_constructor_keys() {
	result := run('new WeakMap([["x", 1]]);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('WeakMap key must be an object')
}

fn test_runtime_weak_collections_are_not_iterable() {
	result := run('var ws = new WeakSet(); typeof ws[Symbol.iterator];', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_weakmap_instance_inherits_constructor() {
	result := run('[WeakMap.prototype.constructor === WeakMap, (new WeakMap()).constructor === WeakMap].join(":");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}
