module veloscript_core

fn test_runtime_iterator_from_to_array_and_static_surface() {
	result := run('var values = Iterator.from([1, 2, 3]).toArray(); values.join("-") + ":" + typeof Iterator + ":" + typeof Iterator.from + ":" + Object.getOwnPropertyNames(Iterator).includes("from");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3:function:function:true'
}

fn test_runtime_iterator_concat_sequences_iterables_lazily() {
	source := 'var opened = []; var a = {[Symbol.iterator]() { opened.push("a"); return [1][Symbol.iterator](); }}; var b = {[Symbol.iterator]() { opened.push("b"); return [2, 3][Symbol.iterator](); }}; var it = Iterator.concat(a, b); var first = it.next(); var second = it.next(); first.value + ":" + second.value + ":" + opened.join("-") + ":" + it.toArray().join("-") + ":" + typeof Iterator.concat + ":" + Iterator.concat.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:a-b:3:function:0'
}

fn test_runtime_iterator_concat_validates_inputs_before_opening() {
	source := 'var gets = 0; var calls = 0; var first = { get [Symbol.iterator]() { gets++; return function() { calls++; return [1][Symbol.iterator](); }; } }; var caught = ""; try { Iterator.concat(first, null); } catch (e) { caught = e.name; } caught + ":" + gets + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1:0'
}

fn test_runtime_iterator_concat_return_closes_active_inner_only() {
	source := 'var returns = 0; var args = -1; var inner = { next() { return {done: false, value: 1}; }, return() { returns++; args = arguments.length; return {}; } }; var iterable = {[Symbol.iterator]() { return inner; }}; var before = Iterator.concat(iterable); before.return("x"); var it = Iterator.concat(iterable); var first = it.next().value; it.return("ignored"); it.return(); first + ":" + returns + ":" + args + ":" + it.next().done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:0:true'
}

fn test_runtime_iterator_concat_uses_class_accessor_iterator_once() {
	source := 'var gets = 0; var calls = 0; var array = [1, 2, 3]; class CountingIterable { get [Symbol.iterator]() { gets++; return function () { calls++; return array[Symbol.iterator](); }; } } var iter = Iterator.concat(new CountingIterable()); var result = [...iter]; gets + ":" + calls + ":" + result.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:1-2-3'
}

fn test_runtime_iterator_concat_accepts_primitive_wrapper_iterables() {
	source := 'var desc = { value: function() { return { next: function() { return { done: true, value: undefined }; } }; }, configurable: true }; Object.defineProperty(Boolean.prototype, Symbol.iterator, desc); Object.defineProperty(Number.prototype, Symbol.iterator, desc); Object.defineProperty(Symbol.prototype, Symbol.iterator, desc); var first = Iterator.concat(Object(true), Object(123), Object(Symbol())).next().done; var second = Iterator.concat(Object("xy")).next().value; first + ":" + second;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:x'
}

fn test_runtime_iterator_map_filter_take_chain() {
	result := run('Iterator.from([1, 2, 3, 4]).map(x => x * 2).filter(x => x > 4).take(2).toArray().join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6-8'
}

fn test_runtime_iterator_from_consumes_generator() {
	result := run('function* gen() { yield "a"; yield "b"; } Iterator.from(gen()).toArray().join("");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab'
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

fn test_runtime_iterator_predicate_helpers() {
	result := run('Iterator.from([1, 2, 3]).some(x => x === 2) + ":" + Iterator.from([2, 4]).every(x => x % 2 === 0) + ":" + Iterator.from(["a", "bb", "c"]).find(x => x.length === 2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:bb'
}

fn test_runtime_iterator_for_each_helper() {
	result := run('var out = ""; Iterator.from(["a", "b"]).forEach((value, index) => { out += value + index; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a0b1'
}
