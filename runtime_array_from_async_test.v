module veloscript_core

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
