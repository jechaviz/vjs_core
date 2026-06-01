module veloscript_core

fn test_runtime_array_from_async_closes_sync_iterator_when_mapper_rejects() {
	source := 'var closed = false; var out = ""; var iterator = { next: function() { return { value: 1, done: false }; }, return: function() { closed = true; return { done: true }; } }; iterator[Symbol.iterator] = function() { return this; }; Array.fromAsync(iterator, function(value) { return Promise.reject(new Error("boom")); }).catch(function(e) { out = closed + ":" + e.name + ":" + e.message; }); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:Error:boom'
}

fn test_runtime_array_from_async_closes_sync_iterator_when_constructed_write_fails() {
	source := 'function C() { Object.defineProperty(this, "0", { writable: true, configurable: false, value: 0 }); } var closed = false; var out = ""; var iterator = { next: function() { return { value: 1, done: false }; }, return: function() { closed = true; return { done: true }; } }; iterator[Symbol.iterator] = function() { return this; }; Array.fromAsync.call(C, iterator).catch(function(e) { out = closed + ":" + e.name; }); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:TypeError'
}
