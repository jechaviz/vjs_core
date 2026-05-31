module veloscript_core

fn test_runtime_date_static_methods_are_readable() {
	result := run('typeof Date.now + ":" + typeof Date.parse + ":" + typeof globalThis.Date.now + ":" + (Date.parse("1970-01-02T00:00:00.000Z") === 86400000);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:true'
}

fn test_runtime_promise_static_methods_are_readable() {
	result := run('typeof globalThis.Promise.resolve + ":" + typeof window.Promise.all + ":" + (Promise.resolve.length === 1) + ":" + (Promise.all.length === 1) + ":" + Object.getOwnPropertyNames(Promise).includes("resolve");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:true:true:true'
}

fn test_runtime_date_promise_statics_are_non_enumerable() {
	result := run('Object.keys(Date).length + ":" + Object.keys(Promise).length + ":" + Object.getOwnPropertyNames(Date).includes("now") + ":" + Object.getOwnPropertyNames(Promise).includes("resolve");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:0:true:true'
}
