module veloscript_core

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

fn test_runtime_async_iterator_prototype_symbol_methods() {
	source := 'async function* gen() {} var aip = Object.getPrototypeOf(Object.getPrototypeOf(gen.prototype)); var calls = 0; var iter = Object.create(aip); iter.return = function() { calls++; return Promise.resolve({done: true}); }; var disposed = ""; aip[Symbol.asyncDispose].call(iter).then(v => { disposed = String(v); }); (aip[Symbol.asyncIterator].call(4) === 4) + ":" + typeof aip[Symbol.asyncDispose] + ":" + aip[Symbol.asyncDispose].name + ":" + aip[Symbol.asyncDispose].length + ":" + calls + ":" + disposed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:function:[Symbol.asyncDispose]:0:1:undefined'
}

fn test_runtime_async_generator_return_and_throw_are_promised() {
	source := 'async function* gen() { yield 1; } var iter = gen(); var out = ""; iter.return(9).then(r => { out += r.value + ":" + r.done; }); iter.throw("x").then(null, e => { out += ":" + e; }); out + ":" + typeof iter.return + ":" + typeof iter.throw;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '9:true:x:function:function'
}
