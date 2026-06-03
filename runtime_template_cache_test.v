module veloscript_core

fn test_template_expression_cache_is_bounded() {
	mut runtime := new_runtime(strict_policy(), empty_dom()) or { panic(err.msg()) }
	for index in 0 .. runtime_template_cache_limit {
		value := runtime.eval_template_expr('${index}') or { panic(err.msg()) }
		assert value.display() == '${index}'
	}
	assert runtime.template_expr_cache.len == runtime_template_cache_limit
	value := runtime.eval_template_expr('${runtime_template_cache_limit + 1}') or {
		panic(err.msg())
	}
	assert value.display() == '${runtime_template_cache_limit + 1}'
	assert runtime.template_expr_cache.len == runtime_template_cache_limit
	assert_template_expr_cached(runtime, '${runtime_template_cache_limit + 1}', true)
	assert_template_expr_cached(runtime, '0', false)
}

fn test_template_expression_cache_reuses_existing_entry_at_limit() {
	mut runtime := new_runtime(strict_policy(), empty_dom()) or { panic(err.msg()) }
	_ := runtime.eval_template_expr('1 + 2') or { panic(err.msg()) }
	for index in 1 .. runtime_template_cache_limit {
		_ := runtime.eval_template_expr('${index}') or { panic(err.msg()) }
	}
	before := runtime.template_expr_cache.len
	first := runtime.eval_template_expr('1 + 2') or { panic(err.msg()) }
	second := runtime.eval_template_expr('1 + 2') or { panic(err.msg()) }
	assert before == runtime_template_cache_limit
	assert first.display() == '3'
	assert second.display() == '3'
	assert runtime.template_expr_cache.len == runtime_template_cache_limit
}

fn test_template_expression_cache_order_compacts_under_churn() {
	mut runtime := new_runtime(strict_policy(), empty_dom()) or { panic(err.msg()) }
	for index in 0 .. runtime_template_cache_limit * 4 {
		value := runtime.eval_template_expr('${index}') or { panic(err.msg()) }
		assert value.display() == '${index}'
	}
	assert runtime.template_expr_cache.len == runtime_template_cache_limit
	assert runtime.template_expr_cache_order.len <= runtime_template_cache_limit * 2
	assert runtime.template_expr_cache_head < runtime_template_cache_limit
	assert_template_expr_cached(runtime, '0', false)
	assert_template_expr_cached(runtime, '${runtime_template_cache_limit * 4 - 1}', true)
}

fn test_template_parts_cache_is_bounded() {
	mut runtime := new_runtime(strict_policy(), empty_dom()) or { panic(err.msg()) }
	for index in 0 .. runtime_template_cache_limit {
		raw := 'slot${index}' + r'${1}'
		value := runtime.expand_template(raw) or { panic(err.msg()) }
		assert value == 'slot${index}1'
	}
	assert runtime.template_parts_cache.len == runtime_template_cache_limit
	value := runtime.expand_template(r'extra${1 + 2}') or { panic(err.msg()) }
	assert value == 'extra3'
	assert runtime.template_parts_cache.len == runtime_template_cache_limit
	assert_template_parts_cached(runtime, r'extra${1 + 2}', true)
	assert_template_parts_cached(runtime, r'slot0${1}', false)
}

fn test_template_parts_cache_reuses_existing_entry_at_limit() {
	mut runtime := new_runtime(strict_policy(), empty_dom()) or { panic(err.msg()) }
	seed := r'hot${1 + 2}'
	_ := runtime.expand_template(seed) or { panic(err.msg()) }
	for index in 1 .. runtime_template_cache_limit {
		raw := 'slot${index}' + r'${1}'
		_ := runtime.expand_template(raw) or { panic(err.msg()) }
	}
	before := runtime.template_parts_cache.len
	first := runtime.expand_template(seed) or { panic(err.msg()) }
	second := runtime.expand_template(seed) or { panic(err.msg()) }
	assert before == runtime_template_cache_limit
	assert first == 'hot3'
	assert second == 'hot3'
	assert runtime.template_parts_cache.len == runtime_template_cache_limit
}

fn test_template_parts_cache_order_compacts_under_churn() {
	mut runtime := new_runtime(strict_policy(), empty_dom()) or { panic(err.msg()) }
	for index in 0 .. runtime_template_cache_limit * 4 {
		raw := 'slot${index}' + r'${1}'
		value := runtime.expand_template(raw) or { panic(err.msg()) }
		assert value == 'slot${index}1'
	}
	assert runtime.template_parts_cache.len == runtime_template_cache_limit
	assert runtime.template_parts_cache_order.len <= runtime_template_cache_limit * 2
	assert runtime.template_parts_cache_head < runtime_template_cache_limit
	assert_template_parts_cached(runtime, r'slot0${1}', false)
	assert_template_parts_cached(runtime, 'slot${runtime_template_cache_limit * 4 - 1}' + r'${1}',
		true)
}

fn assert_template_expr_cached(runtime Runtime, source string, expected bool) {
	if _ := runtime.template_expr_cache[source] {
		assert expected
		return
	}
	assert !expected
}

fn assert_template_parts_cached(runtime Runtime, raw string, expected bool) {
	if _ := runtime.template_parts_cache[raw] {
		assert expected
		return
	}
	assert !expected
}
