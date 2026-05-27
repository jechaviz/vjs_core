module veloscript_core

fn test_runtime_array_push_pop_join() {
	result := run('var a = [1]; a.push(2); var x = a.pop(); a.join("-") + ":" + x;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '1:2'
}

fn test_runtime_string_and_math_builtins() {
	result := run('"abc".charAt(1) + ":" + "abc".length + ":" + Math.max(2, 5);', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'b:3:5'
}

fn test_runtime_array_is_array() {
	result := run('Array.isArray([1]) && !Array.isArray({});', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_array_is_array_rejects_arguments_and_typed_arrays() {
	result := run('(function () { return Array.isArray(arguments); })(1) + ":" + Array.isArray(new Uint8Array(2));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:false'
}

fn test_runtime_new_binds_this_and_returns_object() {
	result := run('function Point(x) { this.x = x; } var p = new Point(7); p.x;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_constructor_return_object_overrides_this() {
	result := run('function Box() { this.x = 1; return {x: 3}; } var b = new Box(); b.x;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3'
}

fn test_runtime_constructor_null_prototype_uses_realm_default_object_prototype() {
	result := run('function Box() {} Box.prototype = null; var b = new Box(); Object.getPrototypeOf(b) === Object.prototype;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_object_keys_and_has_own_property() {
	result := run('var o = {b: 2, a: 1}; Object.keys(o).join(",") + ":" + o.hasOwnProperty("a") + ":" + o.hasOwnProperty("z");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a,b:true:false'
}

fn test_runtime_array_shift_unshift_and_slice() {
	result := run('var a = [2, 3]; var len = a.unshift(1); var first = a.shift(); a.slice(0).join("-") + ":" + first + ":" + len;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-3:1:3'
}
