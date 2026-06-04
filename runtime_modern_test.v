module veloscript_core

fn test_runtime_template_literals_expand_expressions() {
	result := run('var name = "Velo"; var nums = [1, 2, 3]; `Hello \${name}:\${1 + 2}:\${nums.map(x => x * 2).join("-")}`;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Hello Velo:3:2-4-6'
}

fn test_runtime_template_expression_preserves_annex_b_octal_string_escape() {
	source := '`' + '$' + '{' + "'\\07'" + '}` === String.fromCharCode(7);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_spread_syntax_for_arrays_objects_and_calls() {
	result := run('function sum(a, b, c) { return a + b + c; } var a = [0, ...[1, 2], 3,]; var o = {a: 1}; var p = {...o, b: 2,}; a.join("-") + ":" + sum(...[1, 2, 3]) + ":" + (p.a + p.b) + ":" + [..."ab"].join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-1-2-3:6:3:a-b'
}

fn test_runtime_rest_parameters_collect_remaining_args() {
	result := run('function sum(...nums) { return nums.reduce((acc, value) => acc + value, 0); } var join = (first, ...rest) => first + ":" + rest.join("-"); sum(1, 2, 3) + ":" + join("a", "b", "c");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6:a:b-c'
}

fn test_runtime_default_parameters_evaluate_in_call_scope() {
	result := run('function greet(name = "Velo") { return `Hi \${name}`; } var mul = (x = 2, y = x + 1) => x * y; greet() + ":" + greet("JS") + ":" + mul() + ":" + mul(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Hi Velo:Hi JS:6:20'
}

fn test_runtime_object_shorthand_methods_and_function_properties() {
	result := run('var a = 2; var o = {a, add(x) { return this.a + x; }, f: x => x * 2}; o.a + ":" + o.add(3) + ":" + o.f(4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:5:8'
}
