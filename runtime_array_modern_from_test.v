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
