module veloscript_core

fn test_plan_runs_supported_dom_subset() {
	request := EvalRequest{
		source: 'document.title = "Demo";'
	}
	result := plan(request, strict_policy())
	assert result.decision == .run
	assert result.backend == .veloscript
}

fn test_plan_denies_host_capabilities_without_full_backend() {
	request := EvalRequest{
		source: 'fetch("https://example.test")'
	}
	result := plan(request, strict_policy())
	assert result.decision == .deny
	assert result.reason.contains('capability')
}

fn test_plan_routes_full_backend_for_unsupported_compat_syntax() {
	request := EvalRequest{
		source: 'var value = eval("1");'
	}
	result := plan(request, strict_policy())
	assert result.decision == .full_backend
	assert result.backend == .veloscript_full
}

fn test_plan_runs_supported_arrow_functions() {
	request := EvalRequest{
		source: 'const fn = () => document.title; fn();'
	}
	result := plan(request, strict_policy())
	assert result.decision == .run
	assert result.backend == .veloscript
}

fn test_plan_runs_supported_promise_seed() {
	request := EvalRequest{
		source: 'Promise.resolve(1).then(x => x + 1);'
	}
	result := plan(request, strict_policy())
	assert result.decision == .run
	assert result.backend == .veloscript
}

fn test_plan_runs_supported_generator_seed() {
	request := EvalRequest{
		source: 'function* gen() { yield 1; } gen().next().value;'
	}
	result := plan(request, strict_policy())
	assert result.decision == .run
	assert result.backend == .veloscript
}

fn test_plan_runs_supported_async_await_seed() {
	request := EvalRequest{
		source: 'async function f() { return await Promise.resolve(1); } f();'
	}
	result := plan(request, strict_policy())
	assert result.decision == .run
	assert result.backend == .veloscript
}
