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
