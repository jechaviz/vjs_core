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

fn test_runtime_using_declaration_disposes_block_lifo() {
	source := 'var out = ""; { using first = { [Symbol.dispose](){ out += "a"; } }; using second = { [Symbol.dispose](){ out += "b"; } }; out += "body"; } out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'bodyba'
}

fn test_runtime_using_declaration_disposes_on_function_return() {
	source := 'var out = ""; function f(){ using item = { [Symbol.dispose](){ out += "d"; } }; return "r"; } f() + ":" + out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'r:d'
}

fn test_runtime_using_declaration_top_level_and_block_scope() {
	source := 'var out = ""; using top = { [Symbol.dispose](){ out += "t"; } }; { using inner = null; out += typeof inner; } try { inner; } catch (e) { out += ":" + e.name; } out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'object:ReferenceError'
}

fn test_runtime_using_declaration_nullish_and_non_disposable() {
	source := 'var ok = ""; { using a = null; using b = undefined; ok = "ok"; } var caught = ""; try { { using bad = {}; } } catch (e) { caught = e.name; } ok + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'ok:TypeError'
}

fn test_runtime_await_using_declaration_disposes_async_resource() {
	source := 'var out = ""; async function f(){ { await using item = { [Symbol.asyncDispose](){ out += "a"; return Promise.resolve("done"); } }; out += "body"; } return out; } var seen = ""; f().then(v => { seen = v; }); seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'bodya'
}

fn test_runtime_await_using_declaration_accepts_sync_disposable_fallback() {
	source := 'var out = ""; { await using item = { [Symbol.dispose](){ out += "s"; } }; out += "body"; } out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'bodys'
}

fn test_runtime_await_using_declaration_rejects_non_disposable() {
	source := 'var caught = ""; try { { await using bad = {}; } } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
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

fn test_runtime_async_disposable_stack_prototype_own_descriptors() {
	source := 'var p = AsyncDisposableStack.prototype; var c = Object.getOwnPropertyDescriptor(p, "constructor"); var adopt = Object.getOwnPropertyDescriptor(p, "adopt"); var defer = Object.getOwnPropertyDescriptor(p, "defer"); var dispose = Object.getOwnPropertyDescriptor(p, "disposeAsync"); var asyncDispose = Object.getOwnPropertyDescriptor(p, Symbol.asyncDispose); var tag = Object.getOwnPropertyDescriptor(p, Symbol.toStringTag); var names = Object.getOwnPropertyNames(p); var symbols = Object.getOwnPropertySymbols(p); (c.value === AsyncDisposableStack) + ":" + c.writable + ":" + c.enumerable + ":" + c.configurable + ":" + adopt.value.length + ":" + defer.value.length + ":" + dispose.value.name + ":" + dispose.value.length + ":" + (asyncDispose.value === dispose.value) + ":" + asyncDispose.writable + ":" + asyncDispose.enumerable + ":" + asyncDispose.configurable + ":" + tag.value + ":" + tag.writable + ":" + tag.enumerable + ":" + tag.configurable + ":" + names.includes("constructor") + ":" + names.includes("adopt") + ":" + names.includes("disposeAsync") + ":" + symbols.includes(Symbol.asyncDispose) + ":" + symbols.includes(Symbol.toStringTag);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:true:2:1:disposeAsync:0:true:true:false:true:AsyncDisposableStack:false:false:true:true:true:true:true:true'
}

fn test_runtime_disposable_stack_prototype_disposed_is_own_accessor() {
	source := 'var sd = Object.getOwnPropertyDescriptor(DisposableStack.prototype, "disposed"); var ad = Object.getOwnPropertyDescriptor(AsyncDisposableStack.prototype, "disposed"); Object.hasOwn(DisposableStack.prototype, "disposed") + ":" + typeof sd.get + ":" + sd.set + ":" + sd.enumerable + ":" + sd.configurable + ":" + Object.hasOwn(AsyncDisposableStack.prototype, "disposed") + ":" + typeof ad.get + ":" + ad.set + ":" + ad.enumerable + ":" + ad.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:function:undefined:false:true:true:function:undefined:false:true'
}
