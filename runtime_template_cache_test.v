module veloscript_core

fn test_template_expression_cache_is_bounded() {
	mut runtime := new_runtime(strict_policy(), empty_dom()) or { panic(err.msg()) }
	for index in 0 .. runtime_template_expr_cache_limit {
		value := runtime.eval_template_expr('${index}') or { panic(err.msg()) }
		assert value.display() == '${index}'
	}
	assert runtime.template_expr_cache.len == runtime_template_expr_cache_limit
	value := runtime.eval_template_expr('${runtime_template_expr_cache_limit + 1}') or {
		panic(err.msg())
	}
	assert value.display() == '${runtime_template_expr_cache_limit + 1}'
	assert runtime.template_expr_cache.len == runtime_template_expr_cache_limit
}

fn test_template_expression_cache_reuses_existing_entry_at_limit() {
	mut runtime := new_runtime(strict_policy(), empty_dom()) or { panic(err.msg()) }
	_ := runtime.eval_template_expr('1 + 2') or { panic(err.msg()) }
	for index in 1 .. runtime_template_expr_cache_limit {
		_ := runtime.eval_template_expr('${index}') or { panic(err.msg()) }
	}
	before := runtime.template_expr_cache.len
	first := runtime.eval_template_expr('1 + 2') or { panic(err.msg()) }
	second := runtime.eval_template_expr('1 + 2') or { panic(err.msg()) }
	assert before == runtime_template_expr_cache_limit
	assert first.display() == '3'
	assert second.display() == '3'
	assert runtime.template_expr_cache.len == runtime_template_expr_cache_limit
}
