module veloscript_core

fn test_runtime_promise_race_resolves_first_settled_value() {
	result := run('var out = ""; Promise.race([Promise.resolve("a"), Promise.resolve("b")]).then(v => { out = v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a'
}

fn test_runtime_promise_all_settled_reports_status_objects() {
	result := run('var out = ""; Promise.allSettled([Promise.resolve(1), Promise.reject("bad"), 3]).then(r => { out = r[0].status + ":" + r[0].value + ":" + r[1].status + ":" + r[1].reason + ":" + r[2].value; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'fulfilled:1:rejected:bad:3'
}

fn test_runtime_promise_any_resolves_first_fulfilled_value() {
	result := run('var out = ""; Promise.any([Promise.reject("bad"), Promise.resolve("ok")]).then(v => { out = v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ok'
}

fn test_runtime_promise_any_rejects_with_aggregate_error() {
	result := run('var out = ""; Promise.any([Promise.reject("a"), Promise.reject("b")]).catch(e => { out = e.name + ":" + e.errors.join("-"); }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'AggregateError:a-b'
}

fn test_runtime_modern_promise_statics_are_readable_and_detachable() {
	result := run('var race = Promise.race; var any = window.Promise.any; typeof Promise.allSettled + ":" + typeof race + ":" + typeof any + ":" + Object.keys(Promise).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:0'
}
