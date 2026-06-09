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

fn test_runtime_object_create_defines_seed_properties() {
	result := run('var proto = {p: 1}; var o = Object.create(proto, {x: {value: 2, enumerable: true}, y: {value: 3}}); Object.getPrototypeOf(o).p + ":" + o.x + ":" + o.y + ":" + Object.keys(o).join(",") + ":" + Object.getOwnPropertyNames(o).join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:3:x:x,y'
}

fn test_runtime_object_create_null_defines_seed_properties() {
	result := run('var o = Object.create(null, {x: {value: 4, enumerable: true}}); (Object.getPrototypeOf(o) === null) + ":" + o.x + ":" + Object.keys(o).join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:4:x'
}

fn test_runtime_object_create_undefined_properties_are_ignored() {
	result := run('var o = Object.create({a: 1}, undefined); o.a + ":" + Object.keys(o).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:0'
}

fn test_runtime_object_create_invalid_prototype_throws_js_type_error() {
	source := 'var names = []; for (var value of [undefined, 0, true]) { try { Object.create(value); } catch (error) { names.push(error.name); } } try { Object.create(); } catch (error) { names.push(error.name); } names.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError,TypeError,TypeError,TypeError'
}

fn test_runtime_object_create_properties_gets_descriptor_values() {
	source := 'var result = false; Object.defineProperty(Math, "prop", { get: function() { result = this === Math; return {}; }, enumerable: true, configurable: true }); var newObj = Object.create({}, Math); result + ":" + newObj.hasOwnProperty("prop");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_object_create_properties_accepts_date_object() {
	source := 'var props = new Date(0); var result = false; Object.defineProperty(props, "prop", { get: function() { result = this instanceof Date; return {}; }, enumerable: true }); var newObj = Object.create({}, props); result + ":" + newObj.hasOwnProperty("prop");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_object_create_descriptor_configurable_uses_prototype_and_getter() {
	source := 'var proto = { configurable: true }; var inherited = Object.create(proto); var ownGetter = {}; Object.defineProperty(ownGetter, "configurable", { get: function() { return true; } }); var inheritedGetterProto = {}; Object.defineProperty(inheritedGetterProto, "configurable", { get: function() { return true; } }); var inheritedGetter = Object.create(inheritedGetterProto); var a = Object.create({}, { prop: inherited }); var b = Object.create({}, { prop: ownGetter }); var c = Object.create({}, { prop: inheritedGetter }); var before = a.hasOwnProperty("prop") + ":" + b.hasOwnProperty("prop") + ":" + c.hasOwnProperty("prop"); delete a.prop; delete b.prop; delete c.prop; before + ":" + a.hasOwnProperty("prop") + ":" + b.hasOwnProperty("prop") + ":" + c.hasOwnProperty("prop");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:false:false:false'
}
