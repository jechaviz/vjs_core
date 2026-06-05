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

fn test_runtime_for_await_of_rejected_sync_iterator_value_closes_iterator() {
	source := 'async function f() { var returnCount = 0; var caught = false; var syncIterator = { [Symbol.iterator]: function() { return { next: function() { return { value: Promise.reject("reject"), done: false }; }, return: function() { returnCount += 1; } }; } }; try { for await (let _ of syncIterator) {} } catch (e) { caught = e === "reject"; } return returnCount + ":" + caught; } var seen = ""; f().then(function(value) { seen = value; }); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:true'
}

fn test_runtime_for_await_of_consumes_custom_iterables() {
	source := 'async function f() { var out = ""; var iterable = { [Symbol.iterator]: function(){ var i = 0; return { next: function(){ i++; return i > 2 ? {done: true} : {done: false, value: Promise.resolve(i)}; } }; } }; for await (let x of iterable) { out += x; } return out; } var seen = ""; f().then(v => { seen = v; }); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '12'
}

fn test_runtime_for_await_of_accepts_binding_patterns() {
	source := 'async function f() { var out = ""; for await (let [x, y] of [Promise.resolve([1, 2]), [3, 4]]) { out += x + y; } for await (const {value} of [Promise.resolve({value: 5})]) { out += ":" + value; } return out; } var seen = ""; f().then(v => { seen = v; }); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '37:5'
}

fn test_runtime_for_await_of_lexical_binding_does_not_leak() {
	source := 'async function f() { for await (let x of [1]) {} try { x; } catch (e) { return e.name; } return "leaked"; } var seen = ""; f().then(v => { seen = v; }); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ReferenceError'
}
