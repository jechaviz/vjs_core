module veloscript_core

fn test_runtime_basic_class_constructor_and_methods() {
	result := run('class Point { constructor(x = 1, y = 2) { this.x = x; this.y = y; } sum(...extra) { return this.x + this.y + extra.length; } } var p = new Point(3, 4); var q = new Point(); p.sum("a") + ":" + q.sum();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8:3'
}

fn test_runtime_basic_class_extends_inherits_constructor_and_methods() {
	result := run('class Point { constructor(x, y) { this.x = x; this.y = y; } sum() { return this.x + this.y; } } class NamedPoint extends Point { label() { return this.sum() + ":ok"; } } var p = new NamedPoint(3, 4); p.sum() + ":" + p.label();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:7:ok'
}

fn test_runtime_instanceof_for_named_constructors_and_classes() {
	result := run('function Box() {} class Point {} var b = new Box(); var p = new Point(); (b instanceof Box) + ":" + (p instanceof Point) + ":" + ({} instanceof Point);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false'
}

fn test_runtime_nullish_coalescing() {
	result := run('(null ?? "fallback") + ":" + (undefined ?? "u") + ":" + (0 ?? 5) + ":" + ("" ?? "x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'fallback:u:0:'
}

fn test_runtime_optional_chaining_reads_members_and_indexes() {
	result := run('var missing = null; var o = {x: 2}; var a = [7]; (missing?.x ?? "fallback") + ":" + o?.x + ":" + missing?.[boom()] + ":" + a?.[0];',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'fallback:2:undefined:7'
}

fn test_runtime_optional_chaining_calls_functions_and_methods() {
	result := run('var maybe = null; var o = {v: 3, get() { return this.v; }}; var f = x => x + 1; (maybe?.(1) ?? "none") + ":" + f?.(4) + ":" + o.get?.();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'none:5:3'
}

fn test_runtime_optional_chaining_calls_indexed_methods() {
	source := 'var calls = 0; function boom(){ calls++; return "get"; } var missing = null; var o = {v: 4, get() { return this.v; }, bad: 1}; var caught = ""; try { o.bad?.(); } catch (e) { caught = e.name; } (missing?.[boom()]() ?? "none") + ":" + calls + ":" + o?.["get"]() + ":" + o["get"]?.() + ":" + (o["none"]?.() ?? "none") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'none:0:4:4:none:TypeError'
}
