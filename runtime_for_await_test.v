module veloscript_core

fn test_runtime_for_await_of_unwraps_settled_promises() {
	result := run('async function f() { var out = 0; for await (let x of [Promise.resolve(1), Promise.resolve(2), 3]) { out += x; } return out; } var seen = 0; f().then(v => { seen = v; }); seen;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_for_await_of_rejection_is_catchable() {
	result := run('async function f() { try { for await (let x of [Promise.reject("bad")]) { } return "no"; } catch (e) { return e + ":ok"; } } var seen = ""; f().then(v => { seen = v; }); seen;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bad:ok'
}

fn test_runtime_for_await_of_consumes_custom_iterables() {
	source := 'async function f() { var out = ""; var iterable = { [Symbol.iterator]: function(){ var i = 0; return { next: function(){ i++; return i > 2 ? {done: true} : {done: false, value: Promise.resolve(i)}; } }; } }; for await (let x of iterable) { out += x; } return out; } var seen = ""; f().then(v => { seen = v; }); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '12'
}
