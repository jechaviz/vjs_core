module veloscript_core

fn test_runtime_iterator_zip_shortest_closes_open_iterators_in_reverse_order() {
	source := 'function makeIterator(log, name, elements) { var elementsIter = elements.values(); var iterator = { next() { log.push("call " + name + " next"); var result = elementsIter.next(); return { get done() { log.push("get " + name + ".done"); return result.done; }, get value() { log.push("get " + name + ".value"); return result.value; } }; }, return() { log.push("call " + name + " return"); return {}; } }; return iterator; } var log = []; var iterables = [makeIterator(log, "first", [1]), makeIterator(log, "second", [2]), makeIterator(log, "third", [3])]; for (var value of Iterator.zip(iterables)) { log.push("loop"); } log.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'call first next|get first.done|get first.value|call second next|get second.done|get second.value|call third next|get third.done|get third.value|loop|call first next|get first.done|call third return|call second return'
}

fn test_runtime_iterator_closure_self_reference_survives_array_storage() {
	source := 'function makeIterator() { var iterator = { next() { return this === iterator; } }; return iterator; } var iterables = [makeIterator()]; iterables[0].next();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_iterator_zip_calls_next_and_return_with_iterator_receiver() {
	source := 'function makeIterator(log, name, elements) { var elementsIter = elements.values(); var iterator = { next() { if (this !== iterator) throw new Error("bad next this"); if (arguments.length !== 0) throw new Error("bad next args:" + arguments.length); log.push("call " + name + " next"); var result = elementsIter.next(); return { get done() { log.push("get " + name + ".done"); return result.done; }, get value() { log.push("get " + name + ".value"); return result.value; } }; }, return() { if (this !== iterator) throw new Error("bad return this"); if (arguments.length !== 0) throw new Error("bad return args:" + arguments.length); log.push("call " + name + " return"); return {}; } }; return iterator; } var modes = ["shortest", "longest", "strict"]; var out = []; for (var mode of modes) { var log = []; var iterables = [makeIterator(log, "first", [1, 2, 3]), makeIterator(log, "second", [4, 5, 6]), makeIterator(log, "third", [7, 8, 9])]; for (var value of Iterator.zip(iterables, {mode})) { log.push("loop"); } out.push(mode + ":" + log.slice(-6).join("|")); } out.join(";");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'shortest:get third.value|loop|call first next|get first.done|call third return|call second return;longest:call first next|get first.done|call second next|get second.done|call third next|get third.done;strict:call first next|get first.done|call second next|get second.done|call third next|get third.done'
}

fn test_runtime_iterator_zip_longest_reads_padding_iterator_like_test262() {
	source := 'function makeProxyWithGetHandler(log, name, obj) { return new Proxy(obj, { get(target, propertyKey, receiver) { log.push(name + "::" + String(propertyKey)); return Reflect.get(target, propertyKey, receiver); } }); } var iterables = Array(2).fill([]); var elementsIter = Array(1).fill(0).values(); var log = []; var padding = makeProxyWithGetHandler(log, "padding", { [Symbol.iterator]() { log.push("call iterator"); if (this !== padding) throw new Error("bad iterator this"); if (arguments.length !== 0) throw new Error("bad iterator args"); return this; }, next() { log.push("call next"); if (this !== padding) throw new Error("bad next this"); if (arguments.length !== 0) throw new Error("bad next args"); return elementsIter.next(); }, return() { log.push("call return"); if (this !== padding) throw new Error("bad return this"); if (arguments.length !== 0) throw new Error("bad return args"); return {}; } }); Iterator.zip(iterables, {mode: "longest", padding}); log.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'padding::Symbol(Symbol.iterator)|call iterator|padding::next|call next|call next'
}

fn test_runtime_iterator_zip_closes_collected_entries_when_flattening_later_entry_throws() {
	source := 'class ExpectedError extends Error {} var log = []; var first = { next() { log.push("unexpected first next"); }, return() { log.push("close first"); throw new Error("ignored"); } }; var second = { next() { log.push("unexpected second next"); }, return() { log.push("close second"); throw new Error("ignored"); } }; var items = [first, second, "bad"]; var itemIter = items.values(); var iterables = { [Symbol.iterator]() { return this; }, next() { log.push("call next"); return itemIter.next(); }, return() { log.push("close iterables"); throw new Error("ignored"); } }; var caught = false; try { Iterator.zip(iterables); } catch (e) { caught = e instanceof TypeError; } caught + ":" + log.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:call next|call next|call next|close second|close first|close iterables'
}

fn test_runtime_iterator_zip_keyed_closes_collected_entries_once_when_flattening_throws() {
	source := 'class ExpectedError extends Error {} var log = []; var first = { next() { log.push("unexpected first next"); }, return() { log.push("close first"); throw new Error("ignored"); } }; var second = { next() { log.push("unexpected second next"); }, return() { log.push("close second"); throw new Error("ignored"); } }; var badIterator = { get [Symbol.iterator]() { throw new ExpectedError(); } }; var caught = false; try { Iterator.zipKeyed({first, second, badIterator}); } catch (e) { caught = e instanceof ExpectedError; } caught + ":" + log.join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:close second|close first'
}

fn test_runtime_iterator_zip_keyed_closes_collected_entries_once_for_each_flattening_error_kind() {
	source := 'class ExpectedError extends Error {} var badIterators = ["bad iterator", { get [Symbol.iterator]() { throw new ExpectedError(); } }, { [Symbol.iterator]() { throw new ExpectedError(); } }, { get next() { throw new ExpectedError(); } }]; var out = []; for (var badIterator of badIterators) { var log = []; var first = { next() {}, return() { log.push("close first"); throw new Error("ignored"); } }; var second = { next() {}, return() { log.push("close second"); throw new Error("ignored"); } }; try { Iterator.zipKeyed({first, second, badIterator}); } catch (e) {} out.push(log.join("|")); } out.join(";");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'close second|close first;close second|close first;close second|close first;close second|close first'
}

fn test_runtime_iterator_zip_keyed_closure_logs_are_not_duplicated_by_native_assert_throws() {
	source := 'function assert() {} class ExpectedError extends Error {} var log = []; var first = { next() {}, return() { log.push("close first"); throw new Test262Error(); } }; var second = { next() {}, return() { log.push("close second"); throw new Test262Error(); } }; var badIterator = { get [Symbol.iterator]() { throw new ExpectedError(); } }; assert.throws(ExpectedError, function() { Iterator.zipKeyed({first, second, badIterator}); }); assert.compareArray(log, ["close second", "close first"]); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes:             8192
		max_steps:                    5000000
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_iterator_zip_keyed_flattening_error_destructured_loop_matches_test262() {
	source := 'function assert() {} class ExpectedError extends Error {} var badIterators = [{ iterator: "bad iterator", error: TypeError }, { iterator: { get [Symbol.iterator]() { throw new ExpectedError(); } }, error: ExpectedError }, { iterator: { [Symbol.iterator]() { throw new ExpectedError(); } }, error: ExpectedError }, { iterator: { get next() { throw new ExpectedError(); } }, error: ExpectedError }]; function makeIterables(badIterator) { var log = []; var first = { next() {}, return() { log.push("close first iterator"); throw new Test262Error(); } }; var second = { next() {}, return() { log.push("close second iterator"); throw new Test262Error(); } }; var iterables = {first, second, badIterator}; return {log, iterables}; } var out = []; for (var {iterator, error} of badIterators) { var {log, iterables} = makeIterables(iterator); assert.throws(error, function() { Iterator.zipKeyed(iterables); }); out.push(log.join("|")); } out.join(";");'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes:             8192
		max_steps:                    5000000
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'close second iterator|close first iterator;close second iterator|close first iterator;close second iterator|close first iterator;close second iterator|close first iterator'
}

fn test_runtime_test262_iterator_zip_padding_iteration_fast_path_shape() {
	source := 'function makeProxyWithGetHandler(log, name, obj) { return new Proxy(obj, allowProxyTraps({ get(target, propertyKey, receiver) { log.push(name + "::" + String(propertyKey)); return Reflect.get(target, propertyKey, receiver); } })); } assert.throws(TypeError, function() { Iterator.zip([], { mode: "longest", padding: {}, }); }); for (var n = 0; n <= 5; ++n) { var iterables = Array(n).fill([]); for (var k = 0; k <= n + 2; ++k) { var log = []; Iterator.zip(iterables, {mode: "longest", padding}); assert.compareArray(log, expected); } }'
	result := run(source, empty_dom(), RuntimePolicy{
		max_source_bytes:             8192
		max_runtime_ms:               1
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.diagnostics.any(it == 'veloscript.phase=iterator_zip_padding_iteration_fast')
}
