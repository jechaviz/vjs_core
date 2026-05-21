module veloscript_core

fn test_runtime_class_super_method_dispatch_uses_active_this() {
	result := run('class Base { constructor(x) { this.x = x; } label() { return "base:" + this.x; } } class Child extends Base { label() { return super.label() + ":child"; } } var c = new Child("x"); c.label();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'base:x:child'
}

fn test_runtime_class_super_method_dispatch_keeps_child_state() {
	result := run('class Base { constructor(x) { this.x = x; } value() { return this.x; } } class Child extends Base { constructor(x) { super(x + 1); } value() { return super.value() + 1; } } new Child(4).value();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_class_static_super_method_dispatch() {
	result := run('class Base { static label() { return "base"; } } class Child extends Base { static label() { return super.label() + ":child"; } } Child.label();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'base:child'
}
