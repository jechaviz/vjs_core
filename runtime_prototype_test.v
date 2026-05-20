module veloscript_core

fn test_runtime_object_create_reads_prototype_property() {
	result := run('var proto = {a: 1}; var o = Object.create(proto); o.a + ":" + Object.hasOwn(o, "a") + ":" + ("a" in o);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:false:true'
}

fn test_runtime_object_get_prototype_of_returns_seed_object() {
	result := run('var proto = {a: 3}; var o = Object.create(proto); Object.getPrototypeOf(o).a;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}

fn test_runtime_object_set_prototype_of_updates_identifier_target() {
	result := run('var o = {}; Object.setPrototypeOf(o, {b: 2}); o.b + ":" + Object.getPrototypeOf(o).b;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:2'
}

fn test_runtime_object_create_null_has_null_prototype() {
	result := run('var o = Object.create(null); Object.getPrototypeOf(o) === null;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_object_keys_ignore_prototype_properties() {
	result := run('var o = Object.create({a: 1}); Object.keys(o).length + ":" + o.a;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '0:1'
}
