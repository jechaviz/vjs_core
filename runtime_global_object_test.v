module veloscript_core

fn test_runtime_global_this_exposes_builtin_objects() {
	result := run('globalThis.Math.max(2, 5) + ":" + globalThis.Array.from("ab").join("-") + ":" + globalThis.String.fromCharCode(86, 83);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:a-b:VS'
}

fn test_runtime_window_exposes_builtin_objects() {
	result := run('window.JSON.parse("{\\"x\\":3}").x + ":" + window.Number.isInteger(3) + ":" + window.Object.is(NaN, NaN);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:true:true'
}

fn test_runtime_global_singleton_objects_keep_strict_identity() {
	source := '[Math === Math, JSON === JSON, Reflect === Reflect, Atomics === Atomics, Temporal === Temporal, document === document, $262 === $262].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true:true:true:true'
}

fn test_runtime_global_objects_keep_builtins_non_enumerable() {
	result := run('Object.keys(globalThis).length + ":" + Object.keys(window).length + ":" + Object.getOwnPropertyNames(globalThis).includes("Math") + ":" + Object.getOwnPropertyNames(window).includes("JSON");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:0:true:true'
}

fn test_runtime_top_level_this_is_global_object() {
	result := run('typeof this.unescape + ":" + typeof this["escape"] + ":" + Object.getOwnPropertyDescriptor(this, "unescape").enumerable;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:function:false'
}

fn test_runtime_global_this_stored_in_array_keeps_identity_and_properties() {
	source := 'var expected = (function(){ return this; })(); var calls = []; function capture(){ calls.push([this, arguments]); } capture(1, 2); (calls[0][0] === expected) + ":" + (calls[0][0].Array === Array) + ":" + calls[0][1].length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:2'
}

fn test_runtime_global_lazy_builtins_delete_without_materializing_all_markers() {
	source := 'var before = Object.getOwnPropertyNames(globalThis).includes("Array"); delete globalThis.Array; before + ":" + Object.getOwnPropertyNames(globalThis).includes("Array") + ":" + Object.hasOwn(globalThis, "Array") + ":" + typeof globalThis.Array + ":" + typeof Array;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:false:undefined:function'
}

fn test_runtime_global_lazy_builtin_writes_keep_non_enumerable_shape() {
	source := 'globalThis.Array = 7; var direct = Object.keys(globalThis).includes("Array") + ":" + Object.getOwnPropertyDescriptor(globalThis, "Array").enumerable + ":" + globalThis.Array; Array = function Foo() {}; direct + ":" + Object.keys(globalThis).includes("Array") + ":" + Object.getOwnPropertyDescriptor(globalThis, "Array").enumerable + ":" + (globalThis.Array === Array);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:false:7:false:false:true'
}

fn test_runtime_global_dollar_named_properties_are_live_bindings() {
	source := [
		r'globalThis.$DONE = function() { return "ok"; };',
		r'var $DONE = globalThis.$DONE;',
		r'typeof globalThis.$DONE + ":" + typeof $DONE + ":" + $DONE();',
	].join('\n')
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:function:ok'
}
