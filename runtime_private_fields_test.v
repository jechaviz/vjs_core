module veloscript_core

fn test_runtime_private_instance_fields_are_hidden_and_readable_in_methods() {
	result := run('class Box { #x = 1; get() { return this.#x; } inc() { this.#x = this.#x + 2; return this.#x; } } var b = new Box(); b.get() + ":" + b.inc() + ":" + Object.keys(b).includes("#x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:3:false'
}

fn test_runtime_private_methods_are_hidden_and_callable_in_methods() {
	result := run('class Box { constructor() { this.x = 3; } #double() { return this.x * 2; } get() { return this.#double(); } } var b = new Box(); b.get() + ":" + Object.keys(b).includes("#double");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6:false'
}

fn test_runtime_private_brand_checks_for_fields_and_methods() {
	result := run('class Box { #x = 1; #m() { return 2; } hasField(obj) { return #x in obj; } hasMethod(obj) { return #m in obj; } } var box = new Box(); box.hasField(box) + ":" + box.hasMethod(box) + ":" + box.hasField({});',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_private_static_brand_checks_are_hidden() {
	result := run('class Box { static #x = 1; static has(obj) { return #x in obj; } } Box.has(Box) + ":" + Box.has({}) + ":" + Object.keys(Box).includes("#x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:false'
}
