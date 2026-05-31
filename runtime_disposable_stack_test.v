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

fn test_runtime_disposable_stack_self_use_is_not_recursive() {
	result := run('var stack = new DisposableStack(); stack.use(stack); stack.dispose(); stack.disposed;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_async_disposable_stack_defer_adopt_and_dispose_async() {
	result := run('var out = ""; var stack = new AsyncDisposableStack(); stack.defer(() => { out += "a"; }); stack.adopt("b", value => { out += value; }); stack.disposeAsync().then(() => { out += ":" + stack.disposed; }); out + ":" + typeof AsyncDisposableStack;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ba:true:function'
}

fn test_runtime_async_disposable_stack_use_symbol_async_dispose() {
	result := run('var out = ""; var item = {}; item[Symbol.asyncDispose] = () => { out += "x"; }; var stack = new AsyncDisposableStack(); var same = stack.use(item); stack.disposeAsync().then(() => { out += stack.disposed; }); (same === item) + ":" + out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:xtrue'
}

fn test_runtime_async_disposable_stack_self_use_is_not_recursive() {
	result := run('var stack = new AsyncDisposableStack(); stack.use(stack); stack.disposeAsync().then(() => {}); stack.disposed;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_async_disposable_stack_move_keeps_async_brand() {
	result := run('var stack1 = new AsyncDisposableStack(); var stack2 = stack1.move(); (stack2 !== stack1) + ":" + (stack2 instanceof AsyncDisposableStack);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}
