module veloscript_core

fn test_runtime_async_function_returns_settled_promise() {
	result := run('async function f() { return 7; } var out = 0; f().then(v => { out = v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_empty_async_function_resolves_undefined() {
	result := run('var out = "unset"; (async function() {})().then(v => { out = String(v); }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined'
}

fn test_runtime_await_unwraps_resolved_promise() {
	result := run('async function f() { var x = await Promise.resolve(4); return x + 6; } var out = 0; f().then(v => { out = v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '10'
}

fn test_runtime_await_rejection_is_catchable() {
	result := run('async function f() { try { await Promise.reject("bad"); return "no"; } catch (e) { return e + ":ok"; } } var out = ""; f().then(v => { out = v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bad:ok'
}

fn test_runtime_async_arrow_awaits_value() {
	result := run('var f = async x => await Promise.resolve(x + 1); var out = 0; f(7).then(v => { out = v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '8'
}

fn test_runtime_async_arrow_block_can_mutate_object_argument() {
	result := run('var resource = { disposed: false }; var f = async r => { r.disposed = true; }; f(resource).then(() => {}); resource.disposed;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_async_object_method_shorthand() {
	result := run('var obj = { async next() { return 3; } }; var out = 0; obj.next().then(v => { out = v; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}

fn test_runtime_async_object_generator_methods_and_literal_names() {
	source := 'var obj = { async *values(x) { yield await Promise.resolve(x + 1); }, async *["named"]() { yield 6; }, async 1() { return await Promise.resolve(5); }, async() { return 9; } }; var out = "" + obj.async(); obj.values(3).next().then(r => { out += ":" + r.value + ":" + r.done; }); obj["named"]().next().then(r => { out += ":" + r.value + ":" + r.done; }); obj[1]().then(v => { out += ":" + v; }); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9:4:false:6:false:5'
}

fn test_runtime_top_level_await_unwraps_resolved_promise() {
	result := run('await Promise.resolve(1);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_top_level_await_rejection_is_catchable() {
	result := run('try { await Promise.reject("bad"); "no"; } catch (e) { e + ":ok"; }',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bad:ok'
}
