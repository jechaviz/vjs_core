module veloscript_core

fn test_runtime_generator_yield_star_closes_custom_iterator_return_result_object() {
	source := 'var iter = {[Symbol.iterator]() { return this; }, next() { return {}; }, return: $262.IsHTMLDDA}; var outer = (function*() { yield* iter; })(); var first = outer.next(); var caught = ""; try { outer.return(""); } catch (e) { caught = e.name; } first.value + ":" + first.done + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'undefined:false:TypeError'
}

fn test_runtime_generator_yield_star_delegates_throw_result_object() {
	source := 'var returnCalls = 0; var iter = {[Symbol.iterator]() { return this; }, next() { return {}; }, throw: $262.IsHTMLDDA, return() { returnCalls += 1; return {done: true}; }}; var outer = (function*() { yield* iter; })(); outer.next(); var caught = ""; try { outer.throw(""); } catch (e) { caught = e.name; } caught + ":" + returnCalls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:0'
}

fn test_runtime_generator_return_yield_star_uses_delegate_throw_completion() {
	source := 'var iter = {[Symbol.iterator]() { return this; }, next() { return {value: 1, done: false}; }, throw() { return {value: 7, done: true}; }}; var outer = (function*() { return yield* iter; })(); var first = outer.next(); var second = outer.throw("boom"); first.value + ":" + first.done + ":" + second.value + ":" + second.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:false:7:true'
}

fn test_runtime_async_generator_return_yield_star_unwraps_delegate_throw_promise() {
	source := 'var obj = {[Symbol.iterator]() { return this; }, next() { return {value: 1, done: false}; }, throw() { return {value: Promise.resolve(42), done: true}; }}; async function* gen() { return yield* obj; } var out = ""; var iter = gen(); iter.next().then(r => { out += r.value + ":" + r.done; iter.throw("boom").then(r2 => { out += ":" + r2.value + ":" + r2.done; }); }); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:false:42:true'
}

fn test_runtime_object_generator_computed_method_iterates_once() {
	source := 'var obj = { *[Symbol.iterator]() { for (var i = 0; i <= 2; i++) yield i; } }; var out = []; for (var value of obj) out.push(value); out.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0,1,2'
}
