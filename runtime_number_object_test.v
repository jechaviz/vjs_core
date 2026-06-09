module veloscript_core

fn test_runtime_number_constructor_default_zero() {
	source := 'var object = new Number(); delete Number.prototype.toString; [typeof Number(), Number(), object.valueOf(), object.toString()].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'number:0:0:[object Number]'
}
