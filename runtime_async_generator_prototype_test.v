module veloscript_core

fn test_runtime_async_generator_prototype_surface() {
	source := 'async function* gen() {} var C = Object.getPrototypeOf(gen); var P = C.prototype; var tag = Object.getOwnPropertyDescriptor(P, Symbol.toStringTag); (Object.getPrototypeOf(gen) === P.constructor) + ":" + typeof P.next + ":" + P.next.name + ":" + P.return.length + ":" + tag.value + ":" + tag.writable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:function:next:1:AsyncGenerator:false'
}

fn test_runtime_async_generator_keeps_inherited_next_across_requests() {
	source := 'async function* gen() { yield 1; yield 2; } var iter = gen(); var first = iter.next(); var second = iter.next(); var out = ""; first.then(r => { out += r.value + ":" + r.done; }); second.then(r => { out += ":" + r.value + ":" + r.done; }); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:false:2:false'
}

fn test_runtime_async_generator_queues_next_while_yield_promise_is_pending() {
	source := 'var resolveLatePromise; function resolveLater() { return new Promise(resolve => { resolveLatePromise = resolve; }); } async function* gen() { yield resolveLater(); yield 2; } var iter = gen(); var first = iter.next(); var second = iter.next(); typeof first + ":" + typeof second + ":" + typeof iter.next + ":" + typeof resolveLatePromise;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'object:object:function:function'
}

fn test_runtime_async_generator_next_rejects_invalid_receiver() {
	source := 'async function* gen() {} var proto = Object.getPrototypeOf(gen).prototype; var rejected = false; proto.next.call({}).then(null, e => { rejected = e instanceof TypeError; }); rejected;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_async_generator_return_rejects_completed_broken_promise() {
	source := 'var unblock; var blocking = new Promise(resolve => { unblock = resolve; }); var unblocked = false; async function* gen() { await blocking; unblocked = true; } var it = gen(); var broken = Promise.resolve(42); Object.defineProperty(broken, "constructor", { get: function() { throw new Error("broken promise"); } }); var out = ""; it.next().then(function() { it.return(broken).then(function() { out = "fulfilled"; }, function(err) { out = unblocked + ":" + err.message; }); }); unblock(); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:broken promise'
}
