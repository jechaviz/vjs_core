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

fn test_runtime_promise_prototype_identity_matches_intrinsics() {
	result := run('Promise.prototype.constructor === Promise && Object.getPrototypeOf(Promise.prototype) === Object.prototype;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_promise_catch_invokes_generic_then() {
	result := run('var target = {}; var seen = ""; var ret = {}; target.then = function(a, b) { seen = (a === undefined) + ":" + b; return ret; }; Promise.prototype.catch.call(target, 7) === ret && seen === "true:7";',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_promise_allows_own_then_override() {
	result := run('var p = Promise.resolve(1); var seen = ""; p.then = function(a, b) { seen = this === p ? "own" : "bad"; return 9; }; p.catch("x") + ":" + seen;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '9:own'
}

fn test_runtime_promise_define_property_own_then_override() {
	result := run('var p = Promise.resolve(1); Object.defineProperty(p, "then", { value: function(a, b) { return this === p ? 8 : 0; }, configurable: true }); p.finally("x");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8'
}

fn test_runtime_promise_generic_then_requires_callable() {
	result := run('try { Promise.prototype.catch.call({ then: 1 }, function() {}); "no"; } catch (e) { e.name; }',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError'
}

fn test_runtime_promise_catch_invokes_primitive_then() {
	result := run('var seen = 0; Boolean.prototype.then = function() { seen++; }; Promise.prototype.catch.call(true); seen;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_promise_constructor_exposes_symbol_species() {
	result := run('var desc = Object.getOwnPropertyDescriptor(Promise, Symbol.species); var receiver = {}; desc.get.call(receiver) === receiver && desc.get.name === "get [Symbol.species]" && desc.get.length === 0;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_promise_then_uses_species_capability() {
	result := run('var p = Promise.resolve(1); var obj = {}; function C(executor) { executor(function(v) { obj.value = v; }, function(e) { obj.error = e; }); return obj; } p.constructor = {}; p.constructor[Symbol.species] = C; p.then(function(v) { return v + 1; }) === obj && obj.value === 2;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_promise_subclass_super_uses_new_target() {
	result := run('class P extends Promise { constructor(executor) { super(executor); } } var p = new P(function() {}); p.constructor === P && p instanceof P;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_promise_resolve_uses_receiver_constructor() {
	result := run('class P extends Promise { constructor(executor) { super(executor); } } var p = P.resolve(1); p.constructor === P && p instanceof P;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}
