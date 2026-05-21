module veloscript_core

fn test_runtime_function_bind_preserves_this_and_bound_args() {
	result := run('function add(a, b) { return this.base + a + b; } var bound = add.bind({base: 10}, 2); bound(3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '15'
}

fn test_runtime_native_function_bind_preserves_bound_args() {
	result := run('var max = Math.max.bind(null, 2, 5); max(3);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_bound_function_ignores_later_call_this_arg() {
	result := run('function add(a) { return this.base + a; } var bound = add.bind({base: 8}); bound.call({base: 0}, 2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '10'
}

fn test_runtime_function_bind_member_is_readable() {
	result := run('function id(x) { return x; } typeof id.bind + ":" + id.bind.name + ":" + id.bind.length + ":" + Object.keys(id).length + ":" + typeof id.bind(null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:bind:1:0:function'
}

fn test_runtime_bound_function_exposes_name_and_length() {
	result := run('function sum(a, b, c) { return a + b + c; } var bound = sum.bind(null, 1); bound.name + ":" + bound.length + ":" + Object.keys(bound).length + ":" + Object.getOwnPropertyNames(bound).join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bound sum:2:0:length,name'
}
