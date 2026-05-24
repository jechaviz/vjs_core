module veloscript_core

fn test_runtime_optional_chaining_skips_dom_call_when_missing() {
	source := 'var missing = document.querySelector(".missing"); missing?.classList.add("on"); missing?.textContent ?? "fallback";'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.ops.len == 0
	assert result.value.display() == 'fallback'
}

fn test_runtime_object_destructuring_declarations() {
	result := run('var o = {a: 1, b: 2, c: 3}; let {a: x, b, ...rest} = o; x + ":" + b + ":" + Object.keys(rest).join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:c'
}

fn test_runtime_array_destructuring_declarations() {
	result := run('let [first, second, ...tail] = [1, 2, 3, 4]; first + ":" + second + ":" + tail.join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:3-4'
}

fn test_runtime_destructuring_assignment() {
	result := run('var a = 0; var b = 0; [a, b] = [3, 4]; var x = 0; ({a: x} = {a: 5}); a + ":" + b + ":" + x;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:4:5'
}

fn test_runtime_destructuring_missing_values_are_undefined() {
	result := run('let {missing} = {}; let [first, second] = [1]; missing + ":" + second;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:undefined'
}

fn test_runtime_destructuring_defaults_only_for_undefined_values() {
	source := 'var count = 0; function next(){ count += 1; return count + 40; } var x; ([x = next()] = []); var base = {}; ([base.y = next()] = [undefined]); x + ":" + base.y + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '41:42:2'
}
