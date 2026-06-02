module veloscript_core

fn iterator_zip_receiver_mode_source(mode string) string {
	return
		'function makeIterator(log, name, elements) { var elementsIter = elements.values(); var iterator = { next() { if (this !== iterator) throw new Error("bad next this"); if (arguments.length !== 0) throw new Error("bad next args:" +
		arguments.length); log.push("call " + name +
		" next"); var result = elementsIter.next(); return { get done() { log.push("get " + name +
		".done"); return result.done; }, get value() { log.push("get " + name +
		".value"); return result.value; } }; }, return() { if (this !== iterator) throw new Error("bad return this"); if (arguments.length !== 0) throw new Error("bad return args:" +
		arguments.length); log.push("call " + name +
		" return"); return {}; } }; return iterator; } var log = []; var iterables = [makeIterator(log, "first", [1, 2, 3]), makeIterator(log, "second", [4, 5, 6]), makeIterator(log, "third", [7, 8, 9])]; for (var value of Iterator.zip(iterables, {mode: "' + mode + '"})) { log.push("loop"); } log.slice(-6).join("|");'
}

fn test_runtime_iterator_zip_shortest_uses_iterator_receiver() {
	result := run(iterator_zip_receiver_mode_source('shortest'), empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'get third.value|loop|call first next|get first.done|call third return|call second return'
}

fn test_runtime_iterator_zip_longest_uses_iterator_receiver() {
	result := run(iterator_zip_receiver_mode_source('longest'), empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'call first next|get first.done|call second next|get second.done|call third next|get third.done'
}

fn test_runtime_iterator_zip_strict_uses_iterator_receiver() {
	result := run(iterator_zip_receiver_mode_source('strict'), empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'call first next|get first.done|call second next|get second.done|call third next|get third.done'
}
