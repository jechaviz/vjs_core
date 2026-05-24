module veloscript_core

fn test_runtime_destructuring_defaults_preserve_is_html_dda() {
	source := 'var IsHTMLDDA = $262.IsHTMLDDA; var count = 0; function next(){ count += 1; } var x; ([x = next()] = [IsHTMLDDA]); var base = {}; ([base.y = next()] = [IsHTMLDDA]); (x === IsHTMLDDA) + ":" + (base.y === IsHTMLDDA) + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:0'
}

fn test_runtime_object_destructuring_defaults_preserve_is_html_dda() {
	source := 'var IsHTMLDDA = $262.IsHTMLDDA; var count = 0; function next(){ count += 1; } var x; ({x = next()} = {x: IsHTMLDDA}); (x === IsHTMLDDA) + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:0'
}

fn test_runtime_destructuring_null_object_fails_clearly() {
	result := run('let {a} = null;', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('object destructuring target')
}

fn test_runtime_for_of_supports_destructuring_binding_patterns() {
	result := run('var out = ""; for (let {name} of [{name: "a"}, {name: "b"}]) { out += name; } for (let [left, right] of [[1, 2], [3, 4]]) { out += ":" + (left + right); } out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab:3:7'
}

fn test_runtime_for_of_supports_destructuring_assignment_patterns() {
	result := run('var first = 0; var second = 0; var out = ""; for ([first, second] of [[2, 3], [4, 5]]) { out += first + second; } out + ":" + first + ":" + second;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '59:4:5'
}

fn test_runtime_function_parameter_destructuring() {
	result := run('function label({name, score}, [first, second]) { return name + ":" + score + ":" + (first + second); } label({name: "Ada", score: 7}, [2, 3]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Ada:7:5'
}
