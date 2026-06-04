module veloscript_core

fn test_runtime_test262_eval_script_member_is_callable() {
	source := 'typeof $262.evalScript + ":" + $262.evalScript("1 + 2");'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:3'
}

fn test_runtime_test262_eval_script_survives_global_alias_define_property() {
	source := 'var global = Function("return this;")(); Object.defineProperty(global, "f", { value: "x", enumerable: true, writable: true, configurable: false }); typeof $262.evalScript + ":" + $262.evalScript("f");'
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:x'
}

fn test_runtime_test262_eval_script_survives_global_descriptor_write_restore() {
	source := [
		'var global = Function("return this;")();',
		'var __defineProperty = Object.defineProperty;',
		'Object.defineProperty(global, "f", { value: "x", enumerable: true, writable: true, configurable: false });',
		'function verify() {',
		'  var originalDesc = Object.getOwnPropertyDescriptor(global, "f");',
		'  var oldValue = global.f;',
		'  global.f = "unlikelyValue";',
		'  global.f = oldValue;',
		'  __defineProperty(global, "f", originalDesc);',
		'}',
		'$262.evalScript("verify();");',
		'typeof $262.evalScript + ":" + $262.evalScript("f");',
	].join('')
	result := run(source, empty_dom(), test262_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:x'
}
