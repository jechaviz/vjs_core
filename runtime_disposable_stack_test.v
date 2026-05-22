module veloscript_core

fn test_runtime_symbol_dispose_statics() {
	result := run('typeof Symbol.dispose + ":" + Symbol.dispose.description + ":" + typeof Symbol.asyncDispose + ":" + Symbol.asyncDispose.description + ":" + Object.getOwnPropertyNames(Symbol).includes("dispose");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'symbol:Symbol.dispose:symbol:Symbol.asyncDispose:true'
}

fn test_runtime_disposable_stack_defer_adopt_and_dispose() {
	result := run('var out = ""; var stack = new DisposableStack(); stack.defer(() => { out += "a"; }); stack.adopt("b", value => { out += value; }); stack.dispose(); out + ":" + stack.disposed;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ba:true'
}

fn test_runtime_disposable_stack_use_symbol_dispose() {
	result := run('var out = ""; var item = {}; item[Symbol.dispose] = () => { out += "x"; }; var stack = new DisposableStack(); var same = stack.use(item); stack.dispose(); (same === item) + ":" + out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:x'
}
