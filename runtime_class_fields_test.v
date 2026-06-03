module veloscript_core

fn test_runtime_class_instance_fields_initialize_before_constructor_body() {
	result := run('class Point { x = 1; y = 2; constructor() { this.y = this.y + 3; } sum() { return this.x + this.y; } } new Point().sum();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_class_static_fields_are_public_constructor_properties() {
	result := run('class Counter { static value = 3; static next() { return this.value + 1; } } Counter.value + ":" + Counter.next() + ":" + Object.keys(Counter).join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:4:value'
}

fn test_runtime_derived_class_fields_initialize_after_super_call() {
	result := run('class Base { constructor(x) { this.x = x; } } class Child extends Base { y = 2; constructor(x) { super(x); } sum() { return this.x + this.y; } } new Child(3).sum();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_class_computed_instance_method_name() {
	result := run('var key = "value"; class Box { [key]() { return 4; } } new Box().value();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4'
}

fn test_runtime_class_computed_static_method_name() {
	result := run('var key = "value"; class Box { static [key]() { return 5; } } Box.value();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_class_computed_instance_and_static_fields() {
	result := run('var name = "count"; class Box { [name] = 6; static [name] = 7; } var box = new Box(); box.count + ":" + Box.count;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6:7'
}

fn test_runtime_class_computed_symbol_field_name() {
	result := run('var key = Symbol("field"); class Box { [key] = 8; } new Box()[key];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8'
}

fn test_runtime_class_literal_method_and_field_names() {
	source := 'class Box { "value"() { return 4; } 1() { return 5; } "field" = 6; static "make"() { return 7; } static 2 = 8; } var box = new Box(); box.value() + ":" + box[1]() + ":" + box.field + ":" + Box.make() + ":" + Box[2];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4:5:6:7:8'
}

fn test_runtime_class_async_methods_and_generators() {
	source := 'class Box { constructor() { this.v = 3; } async value() { return await Promise.resolve(this.v + 1); } async *items() { yield await Promise.resolve(this.v + 2); } static async make() { return 7; } static async *nums() { yield 8; } } var out = ""; var box = new Box(); box.value().then(v => { out += v; }); box.items().next().then(r => { out += ":" + r.value + ":" + r.done; }); Box.make().then(v => { out += ":" + v; }); Box.nums().next().then(r => { out += ":" + r.value + ":" + r.done; }); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '4:5:false:7:8:false'
}

fn test_runtime_class_method_named_async_remains_plain_method() {
	result := run('class Box { async() { return 9; } } new Box().async();', empty_dom(),
		strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9'
}

fn test_runtime_class_static_block_updates_constructor() {
	result := run('class Box { static value = 1; static { this.value += 2; this.extra = this.value * 2; } static read() { return this.extra; } } Box.value + ":" + Box.extra + ":" + Box.read();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:6:6'
}

fn test_runtime_class_static_block_sees_private_static_brand() {
	result := run('class Box { static #x = 1; static { this.ok = #x in this; } } Box.ok + ":" + Object.keys(Box).includes("#x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false'
}
