module veloscript_core

fn test_runtime_generator_declaration_yields_in_order() {
	result := run('function* gen(x) { yield x; var y = x + 1; yield y; } var it = gen(2); var a = it.next(); var b = it.next(); var c = it.next(); a.value + ":" + a.done + ":" + b.value + ":" + b.done + ":" + c.value + ":" + c.done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:false:3:false:undefined:true'
}

fn test_runtime_generator_function_expression_supports_defaults_and_rest() {
	result := run('var gen = function* local(x = 2, ...rest) { yield x + rest.length; }; var first = gen(undefined, "a", "b").next(); first.value + ":" + first.done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:false'
}

fn test_runtime_generator_return_finishes_iteration() {
	result := run('function* gen() { yield 1; return 9; } var it = gen(); var a = it.next(); var b = it.next(); var c = it.next(); a.value + ":" + a.done + ":" + b.value + ":" + b.done + ":" + c.value + ":" + c.done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:false:9:true:undefined:true'
}

fn test_runtime_generator_delegates_yield_star_arrays_and_strings() {
	result := run('function* gen() { yield 0; yield* [1, 2]; yield* "ab"; yield 3; } var it = gen(); var out = []; out.push(it.next().value); out.push(it.next().value); out.push(it.next().value); out.push(it.next().value); out.push(it.next().value); out.push(it.next().value); out.join("-") + ":" + it.next().done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-1-2-a-b-3:true'
}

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

fn test_runtime_generator_exposes_symbol_iterator() {
	result := run('function* gen() { yield 1; yield 2; } var it = gen(); var again = it[Symbol.iterator](); again.next().value + ":" + it.next().value + ":" + Object.keys(it).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:0'
}

fn test_runtime_generator_rejects_new() {
	result := run('function* gen() { yield 1; } new gen();', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('not a constructor')
}

fn test_runtime_async_generator_yields_promised_iterator_results() {
	result := run('async function* gen(x) { yield await Promise.resolve(x); yield x + 1; return x + 2; } var it = gen(3); var out = ""; it.next().then(r => { out += r.value + ":" + r.done; }); it.next().then(r => { out += ":" + r.value + ":" + r.done; }); it.next().then(r => { out += ":" + r.value + ":" + r.done; }); out + ":" + typeof it[Symbol.asyncIterator] + ":" + (it[Symbol.asyncIterator]() === it);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:false:4:false:5:true:function:true'
}

fn test_runtime_async_generator_expression_and_symbol_surface() {
	result := run('var gen = async function* local(x = 1, ...rest) { yield x + rest.length; }; var out = ""; gen(undefined, "a").next().then(r => { out = r.value + ":" + r.done; }); out + ":" + Symbol.asyncIterator.description + ":" + Object.getOwnPropertyNames(Symbol).includes("asyncIterator");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:false:Symbol.asyncIterator:true'
}

fn test_runtime_yield_outside_generator_errors() {
	result := run('yield 1;', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('yield outside generator')
}

fn test_runtime_generator_yields_inside_for_loop() {
	result := run('function* gen() { for (var i = 0; i < 3; i++) { yield i; } yield 9; } var out = []; for (let value of gen()) { out.push(value); } out.join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0,1,2,9'
}

fn test_runtime_generator_while_loop_yields_lazily() {
	source := 'var count = 0; function* gen() { while (true) { count++; yield count; } } var it = gen(); var a = it.next(); var b = it.next(); a.value + ":" + b.value + ":" + count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:2'
}

fn test_runtime_object_generator_computed_method_iterates_once() {
	source := 'var obj = { *[Symbol.iterator]() { for (var i = 0; i <= 2; i++) yield i; } }; var out = []; for (var value of obj) out.push(value); out.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0,1,2'
}
