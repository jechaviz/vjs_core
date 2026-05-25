module veloscript_core

fn test_runtime_labeled_function_declaration_non_strict() {
	result := run('label: function g() {} label1: label2: function f() {} typeof g + ":" + typeof f;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:function'
}

