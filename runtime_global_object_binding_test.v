module veloscript_core

fn test_runtime_non_strict_function_call_binds_nullish_this_to_global() {
	result := run('Function("return this;")() === globalThis;', empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_global_define_property_updates_global_binding() {
	source := 'Object.defineProperty(Function("return this;")(), "f", { value: "x" }); var global = Function("return this;")(); f + ":" + global.f + ":" + Object.getOwnPropertyDescriptor(global, "f").enumerable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'x:x:false'
}

fn test_runtime_cached_global_object_define_property_keeps_identity() {
	source := 'var __globalObject = Function("return this;")(); function fnGlobalObject() { return __globalObject; } Object.defineProperty(fnGlobalObject(), "f", { value: "x", enumerable: false, writable: true, configurable: true }); Object.prototype.hasOwnProperty.call(fnGlobalObject(), "f") + ":" + fnGlobalObject().f + ":" + Object.getOwnPropertyDescriptor(fnGlobalObject(), "f").enumerable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:x:false'
}

fn test_runtime_global_annex_b_function_updates_global_object_property() {
	source := 'var __globalObject = Function("return this;")(); function fnGlobalObject() { return __globalObject; } Object.defineProperty(fnGlobalObject(), "f", { value: "x", enumerable: false, writable: true, configurable: true }); { function f() {} } var desc = Object.getOwnPropertyDescriptor(fnGlobalObject(), "f"); typeof f + ":" + typeof fnGlobalObject().f + ":" + desc.enumerable + ":" + Object.prototype.hasOwnProperty.call(fnGlobalObject(), "f");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:function:false:true'
}

fn test_runtime_global_define_property_descriptor_restores_from_cached_alias() {
	source := 'var __globalObject = Function("return this;")(); function fnGlobalObject() { return __globalObject; } var __defineProperty = Object.defineProperty; var __getOwnPropertyDescriptor = Object.getOwnPropertyDescriptor; Object.defineProperty(fnGlobalObject(), "f", { value: "x", enumerable: true, writable: true, configurable: false }); var originalDesc = __getOwnPropertyDescriptor(fnGlobalObject(), "f"); __defineProperty(fnGlobalObject(), "f", originalDesc); originalDesc.value + ":" + originalDesc.enumerable + ":" + originalDesc.writable + ":" + originalDesc.configurable + ":" + fnGlobalObject().f;'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'x:true:true:false:x'
}
