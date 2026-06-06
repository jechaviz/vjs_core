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

fn test_runtime_generator_return_yield_uses_resume_value() {
	result := run('function* gen() { return yield 1; } var it = gen(); var a = it.next(); var b = it.next(3); a.value + ":" + a.done + ":" + b.value + ":" + b.done;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:false:3:true'
}

fn test_runtime_generator_return_yield_defaults_resume_value() {
	result := run('function* gen() { return yield 1; } var it = gen(); it.next(); var b = it.next(); b.value + ":" + b.done;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'undefined:true'
}

fn test_runtime_generator_assignment_yield_uses_resume_value() {
	source := 'var obj = { foo: 0 }; function* gen() { obj.foo = yield 1; return obj.foo; } var it = gen(); var a = it.next(); var b = it.next(7); a.value + ":" + a.done + ":" + b.value + ":" + b.done + ":" + obj.foo;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:false:7:true:7'
}

fn test_runtime_generator_return_skips_try_after_yield() {
	source := 'var hit = 0; function* gen() { try { yield; hit += 1; } catch (e) { hit += 10; } hit += 100; } var it = gen(); it.next(); var done = it.return(44); done.value + ":" + done.done + ":" + hit;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '44:true:0'
}

fn test_runtime_generator_return_runs_pending_finally() {
	source := 'var fin = 0; var hit = 0; function* gen() { try { yield; hit += 1; } finally { fin += 1; } hit += 100; } var it = gen(); it.next(); var done = it.return(45); done.value + ":" + done.done + ":" + fin + ":" + hit;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '45:true:1:0'
}

fn test_runtime_generator_finally_return_overrides_return_method_value() {
	source := 'function* gen() { try { yield; } finally { return 1; } } var it = gen(); it.next(); var done = it.return(45); done.value + ":" + done.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:true'
}

fn test_runtime_generator_return_skips_assignment_yield_and_runs_finally() {
	source := 'var obj = { foo: "not modified" }; function* gen() { try { obj.foo = yield; } finally { return 1; } } var it = gen(); it.next(); var done = it.return(45); done.value + ":" + done.done + ":" + obj.foo;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:true:not modified'
}

fn test_runtime_generator_throw_enters_suspended_try_catch() {
	source := 'var hit = 0; var marker = {}; function* gen() { yield 1; try { yield 2; hit += 1; } catch (e) { yield e === marker; } yield 3; } var it = gen(); var a = it.next(); var b = it.next(); var c = it.throw(marker); var d = it.next(); a.value + ":" + b.value + ":" + c.value + ":" + c.done + ":" + d.value + ":" + d.done + ":" + hit;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:2:true:false:3:false:0'
}

fn test_runtime_generator_return_inside_throw_finally_discards_pending_throw() {
	source := 'var fin = 0; var hit = 0; function* gen() { try { throw new Error(); } finally { fin += 1; yield; hit += 1; } hit += 100; } var it = gen(); it.next(); var done = it.return(45); done.value + ":" + done.done + ":" + fin + ":" + hit;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '45:true:1:0'
}

fn test_runtime_generator_delegates_yield_star_arrays_and_strings() {
	result := run('function* gen() { yield 0; yield* [1, 2]; yield* "ab"; yield 3; } var it = gen(); var out = []; out.push(it.next().value); out.push(it.next().value); out.push(it.next().value); out.push(it.next().value); out.push(it.next().value); out.push(it.next().value); out.join("-") + ":" + it.next().done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-1-2-a-b-3:true'
}

fn test_runtime_generator_next_rejects_reentrant_resume_and_completes() {
	source := 'var iter; function* gen(value) { iter.next(value); } iter = gen(); var first = ""; try { iter.next(42); } catch (e) { first = e.name; } var second = iter.next(); first + ":" + second.value + ":" + second.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:undefined:true'
}

fn test_runtime_generator_yield_star_consumes_custom_iterables() {
	source := 'function* gen() { var iterable = { [Symbol.iterator]: function(){ var i = 0; return { next: function(){ i++; return i > 2 ? {done: true} : {done: false, value: i}; } }; } }; yield* iterable; } var it = gen(); it.next().value + ":" + it.next().value + ":" + it.next().done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:2:true'
}
