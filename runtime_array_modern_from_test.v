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

fn test_runtime_array_of_call_uses_custom_constructor() {
	source := 'function Coop() {} var coop = Array.of.call(Coop, "Mike", "Rick", "Leo"); coop.length + ":" + coop[0] + ":" + coop[2] + ":" + (coop instanceof Coop);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:Mike:Leo:true'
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

fn test_runtime_array_find_last_helpers_scan_from_end() {
	result := run('var a = [1, 2, 3, 4]; a.findLast(x => x < 4) + ":" + a.findLastIndex(x => x < 4);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:2'
}
