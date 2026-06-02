module veloscript_core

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
