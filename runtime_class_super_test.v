module veloscript_core

fn test_runtime_class_constructor_super_initializes_this() {
	result := run('class Base { constructor(x) { this.x = x; } sum() { return this.x; } } class Child extends Base { constructor(x, y) { super(x); this.y = y; } total() { return this.sum() + this.y; } } var c = new Child(3, 4); c.sum() + ":" + c.total() + ":" + (c instanceof Child);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:7:true'
}

fn test_runtime_class_constructor_super_keeps_child_overrides() {
	result := run('class Base { constructor(x) { this.x = x; } label() { return "base:" + this.x; } } class Child extends Base { constructor(x) { super(x + 1); } label() { return "child:" + this.x; } parentLabel() { return this.x; } } var c = new Child(4); c.label() + ":" + c.parentLabel();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'child:5:5'
}

fn test_runtime_class_extends_is_html_dda_throws_type_error() {
	source := 'var superclass = $262.IsHTMLDDA; var prototypeGets = 0; Object.defineProperty(superclass, "prototype", { get: function() { prototypeGets += 1; } }); var caught = ""; try { class C extends superclass {} } catch (e) { caught = e.name; } caught + ":" + prototypeGets;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:0'
}
