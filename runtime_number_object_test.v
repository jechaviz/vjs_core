module veloscript_core

fn test_runtime_number_constructor_default_zero() {
	source := 'var object = new Number(); delete Number.prototype.toString; [typeof Number(), Number(), object.valueOf(), object.toString()].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'number:0:0:[object Number]'
}

fn test_runtime_number_constructor_reflect_constructible() {
	source := 'var ok = true; try { Reflect.construct(function(){}, [], Number); } catch (e) { ok = false; } var boxed = Reflect.construct(Number, [7], Number); ok + ":" + (boxed instanceof Number) + ":" + boxed.valueOf();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:7'
}

fn test_runtime_number_static_aliases_and_prototype_value() {
	source := 'var same = Number.parseFloat === parseFloat && Number.parseInt === parseInt; var proto = Number.prototype; delete Number.prototype.toString; same + ":" + (proto == 0) + ":" + proto.valueOf() + ":" + proto.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:0:[object Number]'
}
