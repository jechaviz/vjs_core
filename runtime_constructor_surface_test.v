module veloscript_core

fn test_runtime_object_array_globals_are_callable_constructors() {
	result := run('typeof Object + ":" + typeof Array + ":" + Array(1, 2, 3).length + ":" + new Array(2).length + ":" + Object({a: 1}).a + ":" + typeof new Object(null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:3:2:1:object'
}

fn test_runtime_detached_object_array_constructors_and_statics() {
	result := run('var a = globalThis.Array; var o = window.Object; var keys = Object.keys; typeof a + ":" + a.of(1, 2).join("-") + ":" + a.from("ab").join("") + ":" + keys(o({x: 1, y: 2})).join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:1-2:ab:x-y'
}

fn test_runtime_object_constructor_nullish_values_use_object_prototype() {
	source := 'var a = Object(null); var b = new Object(null); var c = Object(void 0); [a.toString(), b.toString(), c.toLocaleString(), a.constructor === Object, b.constructor === Object, a.prototype === b.prototype, typeof a, typeof b].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Object]:[object Object]:[object Object]:true:true:true:object:object'
}

fn test_runtime_object_constructor_alias_and_reflect_nullish_values() {
	source := 'var O = Object; var alias = new O(null); function C(){} var proto = {tag: 7}; C.prototype = proto; var reflected = Reflect.construct(Object, [void 0], C); alias.toString() + ":" + (alias.constructor === Object) + ":" + (Object.getPrototypeOf(reflected) === proto);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Object]:true:true'
}

fn test_runtime_object_constructor_inherits_object_prototype_methods() {
	source := 'Object.hasOwnProperty("prototype") + ":" + Object.propertyIsEnumerable("prototype") + ":" + Object.isPrototypeOf(Function);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:false'
}

fn test_runtime_native_constructors_inherit_mutable_function_prototype() {
	source := 'Function.prototype.myproperty = 1; Array.myproperty + ":" + Array.hasOwnProperty("myproperty");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:false'
}

fn test_runtime_native_constructor_to_string_respects_function_prototype_replacement() {
	source := 'Function.prototype.toString = Object.prototype.toString; Array.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object Function]'
}

fn test_runtime_array_symbol_species_getter_metadata_and_this_value() {
	source := 'var desc = Object.getOwnPropertyDescriptor(Array, Symbol.species); var receiver = {}; (desc.set === undefined) + ":" + desc.get.name + ":" + desc.get.length + ":" + (desc.get.call(receiver) === receiver);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:get [Symbol.species]:0:true'
}

fn test_runtime_native_constructors_report_function_prototype_chain() {
	source := 'Function.prototype.isPrototypeOf(Array) + ":" + Object.prototype.isPrototypeOf(Array);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_native_constructors_read_dynamic_object_prototype_getters() {
	source := 'Object.defineProperty(Object.prototype, "1", { get: function() { return 6.99; }, configurable: true }); Array[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '6.99'
}

fn test_runtime_detached_object_static_helpers() {
	result := run('var values = globalThis.Object.values; var entries = window.Object.entries; var has = Object.hasOwn; values({a: 1, b: 2}).join("-") + ":" + entries({x: 3})[0].join("") + ":" + has({q: 1}, "q");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2:x3:true'
}
