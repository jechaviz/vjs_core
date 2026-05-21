module veloscript_core

fn test_runtime_static_methods_are_readable_functions() {
	result := run('typeof Math.max + ":" + typeof Math.pow + ":" + typeof Number.isNaN + ":" + typeof Number.parseFloat;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:function'
}

fn test_runtime_static_methods_support_detached_calls() {
	result := run('var max = Math.max; var isInteger = Number.isInteger; var parse = Number.parseFloat; max(2, 5, 3) + ":" + isInteger(3) + ":" + parse("3.5x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:true:3.5'
}

fn test_runtime_static_builtins_are_non_enumerable() {
	result := run('Object.keys(Math).length + ":" + Object.keys(Number).length + ":" + Object.getOwnPropertyNames(Math).includes("PI") + ":" + Object.getOwnPropertyNames(Math).includes("max");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:0:true:true'
}
