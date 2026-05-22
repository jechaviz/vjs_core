module veloscript_core

fn test_runtime_iterator_from_to_array_and_static_surface() {
	result := run('var values = Iterator.from([1, 2, 3]).toArray(); values.join("-") + ":" + typeof Iterator + ":" + typeof Iterator.from + ":" + Object.getOwnPropertyNames(Iterator).includes("from");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3:function:function:true'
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
