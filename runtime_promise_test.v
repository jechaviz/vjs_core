module veloscript_core

fn test_runtime_promise_resolve_then_chain() {
	result := run('var out = 0; Promise.resolve(2).then(x => x + 3).then(x => { out = x * 2; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '10'
}

fn test_runtime_promise_reject_catch() {
	result := run('var out = ""; Promise.reject("bad").catch(err => { out = err + ":ok"; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bad:ok'
}

fn test_runtime_promise_instances_have_promise_prototype() {
	result := run('Object.getPrototypeOf(Promise.resolve()) === Promise.prototype;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_new_promise_executor_resolves() {
	result := run('var out = 0; new Promise(resolve => resolve(7)).then(v => { out = v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_promise_all_unwraps_values() {
	result := run('var out = ""; Promise.all([Promise.resolve(1), 2]).then(values => { out = values.join("-"); }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2'
}

fn test_runtime_promise_finally_preserves_value() {
	result := run('var out = ""; Promise.resolve("ok").finally(() => { out = "cleanup"; }).then(v => { out += ":" + v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'cleanup:ok'
}

fn test_runtime_var_without_initializer_is_undefined() {
	result := run('var done; done;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_stored_promise_resolver_settles_later() {
	result := run('var done; var p = new Promise(resolve => { done = resolve; }); done(9); var out = 0; p.then(v => { out = v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '9'
}

fn test_runtime_pending_promise_then_chain_settles_child() {
	result := run('var done; var out = 0; var p = new Promise(resolve => { done = resolve; }); var q = p.then(v => v + 1); q.then(v => { out = v; }); done(4); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_promise_resolve_adopts_pending_promise() {
	result := run('var done; var out = 0; var p = new Promise(resolve => { done = resolve; }); Promise.resolve(p).then(v => { out = v; }); done(6); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_promise_all_waits_for_pending_items() {
	result := run('var done; var out = ""; var p = new Promise(resolve => { done = resolve; }); Promise.all([p, 2]).then(values => { out = values.join("-"); }); done(1); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2'
}

fn test_runtime_pending_promise_catch_waits_for_rejection() {
	result := run('var fail; var out = ""; new Promise((resolve, reject) => { fail = reject; }).catch(err => { out = err; }); fail("bad"); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bad'
}
