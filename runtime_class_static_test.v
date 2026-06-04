module veloscript_core

fn test_runtime_class_static_methods_are_hidden_constructor_properties() {
	result := run('class Counter { static make(x) { return x + 1; } inc() { return 1; } } typeof Counter.make + ":" + Counter.make(4) + ":" + Object.keys(Counter).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:5:0'
}

fn test_runtime_class_static_methods_bind_this_to_constructor() {
	result := run('class Counter { static seed() { return 4; } static make() { return this.seed() + 1; } } Counter.make();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_class_static_methods_inherit_through_extends() {
	result := run('class Base { static base() { return "b"; } } class Child extends Base { static label() { return this.base() + ":c"; } } Child.label() + ":" + Base.base();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'b:c:b'
}

fn test_runtime_class_static_inheritance_uses_constructor_prototype_chain() {
	source := 'class Base { static base() { return "b"; } } class Child extends Base {} ' +
		'Child.base() + ":" + Object.hasOwn(Child, "base") + ":" +
		(Object.getPrototypeOf(Child) === Base);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'b:false:true'
}
