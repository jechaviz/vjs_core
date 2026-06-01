module veloscript_core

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
