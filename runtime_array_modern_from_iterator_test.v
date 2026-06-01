module veloscript_core

fn test_runtime_array_from_internal_iterator_call_does_not_rebind_constructor_this_arg() {
	source := 'var C = function() {}; var items = {}; items[Symbol.iterator] = function() { return { next: function() { return { done: true }; } }; }; var result = Array.from.call(C, items); typeof C + ":" + (C === result) + ":" + (result instanceof C);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:false:true'
}

fn test_runtime_array_from_closes_iterator_when_mapper_throws() {
	source := 'var closeCount = 0; var items = {}; items[Symbol.iterator] = function() { return { return: function() { closeCount += 1; }, next: function() { return { done: false }; } }; }; try { Array.from(items, function() { throw new TypeError("boom"); }); } catch (e) {} closeCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_array_from_closes_iterator_when_constructed_write_fails() {
	source := 'function C() { Object.defineProperty(this, "0", { writable: true, configurable: false }); } var closeCount = 0; var nextResult = { done: false }; var items = {}; items[Symbol.iterator] = function() { return { return: function() { closeCount += 1; }, next: function() { var result = nextResult; nextResult = { done: true }; return result; } }; }; try { Array.from.call(C, items); } catch (e) {} closeCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1'
}

fn test_runtime_array_from_iterator_preserves_this_mutations_from_getters() {
	source := 'var obj = {}; obj[Symbol.iterator] = function() { return { index: 0, isDone: false, next: function() { return { value: this.val, done: this.isDone }; }, get val() { this.index++; if (this.index > 3) this.isDone = true; return this.index; } }; }; Array.from.call(Object, obj).length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}
