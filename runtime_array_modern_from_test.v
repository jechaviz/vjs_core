module veloscript_core

fn test_runtime_array_from_call_uses_custom_constructor() {
	source := 'var thisVal; var args; var C = function() { thisVal = this; args = arguments; }; var result = Array.from.call(C, [1, 2]); (result instanceof C) + ":" + (result.constructor === C) + ":" + (thisVal === result) + ":" + args.length + ":" + result[0] + ":" + result.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:0:1:2'
}

fn test_runtime_array_from_call_uses_object_constructor() {
	result := run('var result = Array.from.call(Object, []); result.constructor === Object;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_from_call_forwards_array_like_length_to_constructor() {
	source := 'function C() { this.args = arguments; } var result = Array.from.call(C, {length: 42}); result.args.length + ":" + result.args[0] + ":" + (result instanceof C) + ":" + result.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:42:true:42'
}

fn test_runtime_array_from_mapper_observes_live_array_updates() {
	source := 'var array = [127, 4, 8, 16]; function mapFn(value, index) { if (index + 1 < array.length) array[index + 1] = 127; return value; } Array.from(array, mapFn).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '127-127-127-127'
}

fn test_runtime_array_from_mapper_observes_live_array_deletions() {
	source := 'var array = [0, 1, -2, 4, -8, 16]; function mapFn(value) { array.splice(array.length - 1, 1); return value; } var out = Array.from(array, mapFn); out.length + ":" + out.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:0-1--2'
}

fn test_runtime_array_from_mapper_persists_global_this_arg() {
	source := 'var array = [0, 1, -2, 4, -8, 16]; var arrayIndex = -1; function mapFn(value) { this.arrayIndex++; if (value !== array[this.arrayIndex]) return "bad"; array.splice(array.length - 1, 1); return value; } var out = Array.from(array, mapFn, this); out.length + ":" + out.join("-") + ":" + this.arrayIndex;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:0-1--2:2'
}

fn test_runtime_array_from_nullish_items_throw_type_error() {
	source := 'var count = 0; for (var value of [null, undefined]) { try { Array.from(value); } catch (e) { if (e.name === "TypeError") count++; } } count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2'
}

fn test_runtime_array_from_non_callable_mapper_throws_type_error() {
	source := 'var count = 0; for (var mapper of [{}, Symbol("mapper")]) { try { Array.from([], mapper); } catch (e) { if (e.name === "TypeError") count++; } } count;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2'
}

fn test_runtime_array_from_iterable_preconstructs_custom_constructor() {
	source := 'function C() { throw new TypeError("boom"); } var items = {}; items[Symbol.iterator] = function() {}; var caught = ""; try { Array.from.call(C, items); } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_from_empty_iterator_preserves_constructed_instance() {
	source := 'var thisVal; var args; var calls = 0; var C = function() { thisVal = this; args = arguments; calls++; }; var items = {}; items[Symbol.iterator] = function() { return { next: function() { return { done: true }; } }; }; var result = Array.from.call(C, items); (result instanceof C) + ":" + (result.constructor === C) + ":" + (thisVal === result) + ":" + args.length + ":" + calls + ":" + result.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:0:1:0'
}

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

fn test_runtime_array_of_call_uses_custom_constructor() {
	source := 'function Coop() {} var coop = Array.of.call(Coop, "Mike", "Rick", "Leo"); coop.length + ":" + coop[0] + ":" + coop[2] + ":" + (coop instanceof Coop);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:Mike:Leo:true'
}

fn test_runtime_array_of_call_propagates_data_property_abrupts() {
	source := 'function T1() { Object.preventExtensions(this); } function T2() { Object.defineProperty(this, 0, { configurable: false, writable: true, enumerable: true }); } var a = ""; var b = ""; try { Array.of.call(T1, "Bob"); a = "no"; } catch (e) { a = e.name; } try { Array.of.call(T2, "Bob"); b = "no"; } catch (e) { b = e.name; } a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_array_of_call_propagates_proxy_define_property_abrupt() {
	source := 'function T() { return new Proxy({}, { defineProperty: function() { throw new TypeError("boom"); } }); } var caught = ""; try { Array.of.call(T, "Bob"); caught = "no"; } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_of_call_persists_proxy_target_writes_without_traps() {
	source := 'function T() { return new Proxy({}, {}); } var out = Array.of.call(T, "Bob"); out.length + ":" + out[0];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:Bob'
}

fn test_runtime_array_of_call_propagates_length_setter_abrupt() {
	source := 'function T() { Object.defineProperty(this, "length", { set: function() { throw new TypeError("boom"); } }); } var caught = ""; try { Array.of.call(T); caught = "no"; } catch (e) { caught = e.name + ":" + e.message; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:boom'
}

fn test_runtime_array_from_async_resolves_sync_iterable() {
	result := run('var out = ""; Array.fromAsync([1, 2, 3], function (value, index) { return this.base + value + index; }, {base: 10}).then(values => { out = values.join("-"); }); out + ":" + typeof Array.fromAsync + ":" + Object.getOwnPropertyNames(Array).includes("fromAsync");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '11-13-15:function:true'
}

fn test_runtime_array_from_async_awaits_values_and_mapper() {
	result := run('var out = ""; Array.fromAsync([Promise.resolve(1), 2], value => Promise.resolve(value + 1)).then(values => { out = values.join("-"); }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-3'
}

fn test_runtime_array_from_async_rejects_source_rejection() {
	result := run('var out = ""; Array.fromAsync([Promise.reject("bad")]).catch(err => { out = err; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bad'
}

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

fn test_runtime_array_find_last_helpers_scan_from_end() {
	result := run('var a = [1, 2, 3, 4]; a.findLast(x => x < 4) + ":" + a.findLastIndex(x => x < 4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:2'
}
