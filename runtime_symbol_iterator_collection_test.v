module veloscript_core

fn test_runtime_collection_symbol_iterators() {
	result := run('var sit = new Set(["a", "b"])[Symbol.iterator](); var mit = new Map([["x", 1]])[Symbol.iterator](); var pair = mit.next().value; sit.next().value + ":" + pair[0] + pair[1] + ":" + mit.next().done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:x1:true'
}

fn test_runtime_string_symbol_iterator_snapshot() {
	result := run('var make = "ab"[Symbol.iterator]; var it = make(); it.next().value + it.next().value + ":" + it.next().done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab:true'
}
