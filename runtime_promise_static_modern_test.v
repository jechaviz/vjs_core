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

fn test_runtime_promise_static_empty_and_default_edges() {
	result := run('var out = ""; Promise.resolve().then(v => { out += (v === undefined); }); Promise.reject().catch(e => { out += ":" + (e === undefined); }); Promise.all([]).then(v => { out += ":" + v.length; }); Promise.allSettled([]).then(v => { out += ":" + v.length; }); Promise.any([]).catch(e => { out += ":" + e.name + ":" + e.errors.length; }); Promise.race([]).then(() => { out += ":race"; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:0:0:AggregateError:0'
}

fn test_runtime_modern_promise_statics_are_readable_and_detachable() {
	result := run('var race = Promise.race; var any = window.Promise.any; typeof Promise.allSettled + ":" + typeof race + ":" + typeof any + ":" + Object.keys(Promise).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:0'
}

fn test_runtime_promise_with_resolvers_resolves_later() {
	result := run('var box = Promise.withResolvers(); var out = 0; box.promise.then(v => { out = v; }); box.resolve(7); out + ":" + (box instanceof Object);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:true'
}

fn test_runtime_promise_with_resolvers_rejects_later() {
	result := run('var box = Promise.withResolvers(); var out = ""; box.promise.catch(e => { out = e; }); box.reject("bad"); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bad'
}

fn test_runtime_promise_try_resolves_adopts_and_rejects_sync_errors() {
	result := run('var out = ""; Promise.try(() => 7).then(v => { out += v; }); Promise.try(x => Promise.resolve(x + 1), 2).then(v => { out += ":" + v; }); Promise.try(() => { throw "bad"; }).catch(e => { out += ":" + e; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7:3:bad'
}

fn test_runtime_promise_statics_assimilate_thenables_seed() {
	result := run('var thenable = { then: function(resolve) { resolve("ok"); } }; var out = ""; Promise.all([thenable]).then(v => { out += "all:" + v[0]; }); Promise.allSettled([thenable]).then(r => { out += ":settled:" + r[0].status + ":" + r[0].value; }); Promise.any([thenable]).then(v => { out += ":any:" + v; }); Promise.race([thenable]).then(v => { out += ":race:" + v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'all:ok:settled:fulfilled:ok:any:ok:race:ok'
}

fn test_runtime_promise_with_resolvers_is_readable_and_detachable() {
	result := run('var wr = Promise.withResolvers; var tr = Promise.try; var thrown = false; try { wr(); } catch (e) { thrown = e instanceof TypeError; } typeof wr + ":" + typeof tr + ":" + thrown + ":" + Promise.withResolvers.length + ":" + Promise.try.length + ":" + Object.keys(Promise).length + ":" + Object.getOwnPropertyNames(Promise).includes("try");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:true:0:1:0:true'
}

fn test_runtime_promise_try_and_with_resolvers_use_receiver_constructor() {
	result := run('var calls = 0; var saved; class SubPromise extends Promise { constructor(executor) { super(executor); saved = executor; calls += 1; } } var a = Promise.try.call(SubPromise, function () { return 5; }); var b = Promise.withResolvers.call(SubPromise).promise; a.constructor === SubPromise && a instanceof SubPromise && b.constructor === SubPromise && b instanceof SubPromise && typeof saved === "function" && calls === 2;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_promise_resolve_reject_require_constructor_receiver() {
	result := run('var out = ""; try { Promise.resolve.call(undefined, 1); } catch (e) { out += e instanceof TypeError; } try { Promise.reject.call(null, 1); } catch (e) { out += ":" + (e instanceof TypeError); } try { Promise.resolve.call(3, 1); } catch (e) { out += ":" + (e instanceof TypeError); } out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_promise_resolve_respects_promise_constructor_identity() {
	result := run('var p = Promise.resolve(1); var same = Promise.resolve(p) === p; p.constructor = null; var fresh = Promise.resolve(p) !== p; var out = ""; Promise.resolve(p).then(v => { out = v; }); same + ":" + fresh + ":" + out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:1'
}

fn test_runtime_promise_resolve_defers_thenable_assimilation_until_then() {
	result := run('var seq = [1]; var p = Promise.resolve({ then: function(resolve) { seq.push(3); resolve(4); } }); seq.push(2); var out = ""; p.then(v => { seq.push(v); out = seq.join("-"); }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3-4'
}

fn test_runtime_promise_all_uses_receiver_constructor_and_resolve() {
	result := run('var calls = 0; var seen = 0; class SubPromise extends Promise { constructor(executor) { super(executor); calls += 1; } static resolve(value) { seen += value; return Promise.resolve(value); } } var p = Promise.all.call(SubPromise, [1, 2]); var out = ""; p.then(v => { out = v.join("-"); }); p.constructor === SubPromise && p instanceof SubPromise && calls >= 1 && seen === 3 && out === "1-2";',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_promise_combinators_reject_non_iterables() {
	result := run('var out = ""; Promise.all(3).catch(e => { out += e instanceof TypeError; }); Promise.race(null).catch(e => { out += ":" + (e instanceof TypeError); }); Promise.any(false).catch(e => { out += ":" + (e instanceof TypeError); }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_promise_all_custom_thenable_resolve_element_once() {
	result := run('var callCount = 0; function C(executor) { executor(function(values) { callCount += 1; if (values[0] !== "ok") callCount = 99; }, function() {}); } C.resolve = function(value) { return value; }; var saved; Promise.all.call(C, [{ then: function(resolve) { saved = resolve; resolve("ok"); resolve("bad"); } }]); saved("late"); callCount;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_promise_all_closes_iterator_when_resolve_throws() {
	result := run('var closed = 0; var calls = 0; var iter = {}; iter[Symbol.iterator] = function() { return { next: function() { calls += 1; return { value: 1, done: false }; }, return: function() { closed += 1; return {}; } }; }; Promise.resolve = function() { throw new Error("boom"); }; Promise.all(iter).catch(function() {}); closed + ":" + calls;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1'
}

fn test_runtime_promise_all_closes_iterator_when_own_then_throws() {
	result := run('var promise = new Promise(function() {}); Object.defineProperty(promise, "then", { value: function() { throw new Error("boom"); } }); var closed = 0; var iter = {}; iter[Symbol.iterator] = function() { return { next: function() { return { value: promise, done: false }; }, return: function() { closed += 1; return {}; } }; }; Promise.all(iter).catch(function() {}); closed;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_promise_combinator_element_functions_expose_length() {
	result := run('var allLength = 0; var anyLength = 0; function C(executor) { executor(function() {}, function() {}); } C.resolve = function(value) { return value; }; Promise.all.call(C, [{ then: function(resolve) { allLength = resolve.length; } }]); Promise.any.call(C, [{ then: function(_, reject) { anyLength = reject.length; } }]); allLength + ":" + anyLength;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1'
}
