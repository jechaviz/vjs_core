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

fn test_runtime_test262_eval_script_uses_global_scope() {
	source := 'var x = 1; $262.evalScript("x = 3; var y = 4;"); x + ":" + y;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:4'
}

fn test_runtime_global_functions_are_readable_non_enumerable() {
	result := run('typeof parseInt + ":" + typeof globalThis.parseFloat + ":" + typeof window.isNaN + ":" + Object.keys(globalThis).includes("parseInt") + ":" + Object.getOwnPropertyNames(globalThis).includes("parseInt");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:false:true'
}

fn test_runtime_global_functions_support_detached_calls() {
	result := run('var p = parseInt; var f = globalThis.parseFloat; var n = window.isNaN; var finite = isFinite; p("42px") + ":" + f("3.5x") + ":" + n(Number("x")) + ":" + finite("5");',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '42:3.5:true:true'
}

fn test_runtime_global_uri_functions_are_readable_non_enumerable() {
	result := run('typeof encodeURI + ":" + typeof globalThis.decodeURI + ":" + typeof window.encodeURIComponent + ":" + Object.keys(globalThis).includes("encodeURI") + ":" + Object.getOwnPropertyNames(globalThis).includes("decodeURIComponent");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:false:true'
}

fn test_runtime_global_uri_functions_encode_decode_utf8() {
	source := 'var snow = String.fromCodePoint(9731); var enc = encodeURIComponent; var dec = globalThis.decodeURIComponent; encodeURI("https://x.test/a b?x=1&mark=" + snow) + "|" + enc("a b&" + snow) + "|" + (decodeURI("https://x.test/a%20b?x=1&mark=%E2%98%83") === "https://x.test/a b?x=1&mark=" + snow) + "|" + (dec("a%20b%26%E2%98%83") === "a b&" + snow);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'https://x.test/a%20b?x=1&mark=%E2%98%83|a%20b%26%E2%98%83|true|true'
}

fn test_runtime_decode_uri_preserves_reserved_escapes() {
	result := run('decodeURI("%3F%23%2F%24%26%2B%2C%3A%3B%3D%40%20") + "x|" + decodeURIComponent("%3F%23%2F%24%26%2B%2C%3A%3B%3D%40%20") + "x";',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '%3F%23%2F%24%26%2B%2C%3A%3B%3D%40 x|?#/$&+,:;=@ x'
}

fn test_runtime_decode_uri_rejects_malformed_escape() {
	result := run('decodeURIComponent("%E0%A4%A");', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('URI malformed')
}

fn test_runtime_global_constructors_support_detached_calls() {
	result := run('var n = globalThis.Number; var s = window.String; var b = Boolean; var e = globalThis.Error; n("42") + ":" + s(7) + ":" + b("") + ":" + e("boom").message + ":" + typeof Number + ":" + typeof globalThis.Boolean + ":" + (e("boom") instanceof Error);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '42:7:false:boom:function:function:true'
}
