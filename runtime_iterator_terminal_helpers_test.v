module veloscript_core

fn test_runtime_iterator_map_filter_take_chain() {
	result := run('Iterator.from([1, 2, 3, 4]).map(x => x * 2).filter(x => x > 4).take(2).toArray().join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6-8'
}

fn test_runtime_iterator_map_reentrant_next_throws() {
	source := 'var loopCount = 0; function* g() { while (true) { loopCount++; yield; } } var enterCount = 0; var iter; function mapper() { enterCount++; iter.next(); } iter = g().map(mapper); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + loopCount + ":" + enterCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1:1'
}

fn test_runtime_iterator_filter_reentrant_next_throws() {
	source := 'var loopCount = 0; function* g() { while (true) { loopCount++; yield loopCount; } } var enterCount = 0; var iter; function predicate() { enterCount++; iter.next(); return true; } iter = g().filter(predicate); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + loopCount + ":" + enterCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1:1'
}

fn test_runtime_iterator_take_reentrant_next_throws() {
	source := 'var enterCount = 0; class TestIterator extends Iterator { next() { enterCount++; iter.next(); return { done: false, value: 1 }; } } var iter = new TestIterator().take(2); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + enterCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_iterator_drop_reentrant_next_throws() {
	source := 'var enterCount = 0; class TestIterator extends Iterator { next() { enterCount++; iter.next(); return { done: false, value: 1 }; } } var iter = new TestIterator().drop(1); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + enterCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_iterator_from_consumes_generator() {
	result := run('function* gen() { yield "a"; yield "b"; } Iterator.from(gen()).toArray().join("");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab'
}

fn test_runtime_iterator_prototype_to_array_is_global_surface_method() {
	result := run('(typeof Iterator.prototype.toArray) + ":" + Object.getOwnPropertyNames(Iterator.prototype).includes("toArray") + ":" + (Object.getPrototypeOf(Iterator.prototype.toArray) === Function.prototype);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:true:true'
}

fn test_runtime_iterator_prototype_to_array_is_inherited_by_generators() {
	source := 'function* gen() { yield 2; yield 1; } var iter = gen(); Iterator.prototype.toArray.call(iter).join("-") + ":" + gen().toArray().join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-1:2-1'
}

fn test_runtime_iterator_subclass_inherits_to_array_and_gets_next_once() {
	source := 'var gets = 0; class TestIterator extends Iterator { get next() { gets++; var n = 3; return function() { return n > 0 ? { done: false, value: --n } : { done: true }; }; } } var iterator = new TestIterator(); iterator.toArray().join("-") + ":" + gets + ":" + (iterator instanceof Iterator);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-1-0:1:true'
}

fn test_runtime_iterator_helper_for_of_keeps_active_slot() {
	source := 'var gets = 0; var calls = 0; class TestIterator extends Iterator { get next() { gets++; var n = 4; return function() { calls++; return n > 0 ? { done: false, value: --n } : { done: true }; }; } } var seen = 0; for (const value of new TestIterator().map(x => x)) { seen++; } seen + ":" + calls + ":" + gets;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:5:1'
}

fn test_runtime_iterator_prototype_to_array_supports_plain_iterators() {
	source := 'var count = 2; var plain = { next() { return count-- > 0 ? { done: false, value: count } : { done: true }; } }; var caught = ""; try { Iterator.prototype.toArray.call(null); } catch (e) { caught = e.name; } Iterator.prototype.toArray.call(plain).join("-") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-0:TypeError'
}

fn test_runtime_iterator_helpers_consume_remaining_values() {
	result := run('var it = Iterator.from(["a", "b", "c"]); var first = it.next().value; first + ":" + it.map((x, index) => x + index).toArray().join("-") + ":" + it.next().done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:b0-c1:true'
}

fn test_runtime_iterator_drop_flat_map_and_reduce_helpers() {
	result := run('Iterator.from([1, 2, 3]).drop(1).flatMap(x => [x, x * 10]).reduce((sum, value) => sum + value, 0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '55'
}

fn test_runtime_iterator_flat_map_is_lazy_across_inner_iterator() {
	source := 'var calls = 0; var iter = Iterator.from([1, 2]).flatMap(x => { calls++; return [x, x + 10]; }); var a = iter.next().value; var b = iter.next().value; calls + ":" + a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:11'
}

fn test_runtime_iterator_flat_map_rejects_reentrant_next() {
	source := 'var enter = 0; var iter; class TestIterator extends Iterator { next() { enter++; iter.next(); return { done: false, value: [1] }; } } iter = new TestIterator().flatMap(x => x); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + enter;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_iterator_flat_map_accepts_boxed_primitive_iterables() {
	source := 'Number.prototype[Symbol.iterator] = function* () { let i = 0; let target = this >>> 0; while (i < target) { yield i; ++i; } }; Iterator.from([0]).flatMap(() => new Number(3)).toArray().join("-") + ":" + Array.from(3).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-1-2:0-1-2'
}

fn test_runtime_iterator_predicate_helpers() {
	result := run('Iterator.from([1, 2, 3]).some(x => x === 2) + ":" + Iterator.from([2, 4]).every(x => x % 2 === 0) + ":" + Iterator.from(["a", "bb", "c"]).find(x => x.length === 2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:bb'
}

fn test_runtime_iterator_terminal_predicates_support_plain_iterators_and_close() {
	source := 'var count = 0; var plain = { next() { return count < 3 ? { done: false, value: count++ } : { done: true }; } }; var some = Iterator.prototype.some.call(plain, v => v === 1); var rest = plain.next().value; var closed = 0; class TestIterator extends Iterator { next() { return { done: false, value: 1 }; } return() { closed++; return {}; } } var caught = ""; try { new TestIterator().find(() => { throw new Error("boom"); }); } catch (e) { caught = e.name; } some + ":" + rest + ":" + caught + ":" + closed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:2:Error:1'
}

fn test_runtime_iterator_for_each_helper() {
	result := run('var out = ""; Iterator.from(["a", "b"]).forEach((value, index) => { out += value + index; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a0b1'
}

fn test_runtime_iterator_reduce_for_each_support_plain_iterators_and_close() {
	source := 'var count = 0; var plain = { next() { return count < 3 ? { done: false, value: ++count } : { done: true }; } }; var sum = Iterator.prototype.reduce.call(plain, (memo, value, index) => memo + value + index, 0); var n = 0; var out = ""; Iterator.prototype.forEach.call({ next() { return n < 2 ? { done: false, value: n++ } : { done: true }; } }, (value, index) => { out += value + ":" + index + "|"; }); var closed = 0; class TestIterator extends Iterator { next() { return { done: false, value: 1 }; } return() { closed++; return {}; } } var caught = ""; try { new TestIterator().forEach(() => { throw new Error("boom"); }); } catch (e) { caught = e.name; } sum + ":" + out + ":" + caught + ":" + closed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '9:0:0|1:1|:Error:1'
}
