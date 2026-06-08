module veloscript_core

fn test_runtime_reflect_construct_collections_use_other_realm_default_prototypes() {
	source := 'var other = $262.createRealm().global; var C = new other.Function(); C.prototype = null; var map = Reflect.construct(Map, [], C); var set = Reflect.construct(Set, [], C); var key = {}; var weakMap = Reflect.construct(WeakMap, [], C); var weakSet = Reflect.construct(WeakSet, [], C); map.set("x", 1); set.add(2); weakMap.set(key, 3); weakSet.add(key); [(Object.getPrototypeOf(map) === other.Map.prototype), map.get("x"), (Object.getPrototypeOf(set) === other.Set.prototype), set.has(2), (Object.getPrototypeOf(weakMap) === other.WeakMap.prototype), weakMap.get(key), (Object.getPrototypeOf(weakSet) === other.WeakSet.prototype), weakSet.has(key)].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1:true:true:true:3:true:true'
}
