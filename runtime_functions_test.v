module veloscript_core

fn test_runtime_function_constructor_uses_runtime_to_string() {
	source := 'var calls = []; var param = { toString: function(){ calls.push("param"); return "x"; } }; var body = { toString: function(){ calls.push("body"); return "return x + 1;"; } }; var symbol = ""; try { Function(Symbol("x"), ""); } catch (e) { symbol = e.name; } var fn = Function(param, body); calls.join(",") + ":" + fn(4) + ":" + symbol;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'param,body:5:TypeError'
}

fn test_runtime_for_loop_updates_state() {
	result := run('var sum = 0; for (var i = 0; i < 4; i = i + 1) { sum = sum + i; } sum;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_for_loop_accepts_single_statement_body() {
	source := 'var obj = { length: 2 }; var arr = [3, 4]; for (var i = 0; i < obj.length; i++) obj[i] = arr[i]; obj[0] + ":" + obj[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:4'
}

fn test_runtime_var_declaration_accepts_comma_list_seed() {
	result := run('function f() { var a, b = 2, c; a = 1; c = 3; return a + b + c; } f();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_assigns_nested_function_prototype_member_seed() {
	result := run('function F() {} F.prototype.label = "ok"; F.prototype.label + ":" + Object.keys(F).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ok:0'
}

fn test_runtime_calls_user_function() {
	result := run('function add(a, b) { return a + b; } add(2, 3);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_function_has_local_params() {
	result := run('let x = 1; function f(x) { return x + 1; } f(4);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_function_can_touch_dom() {
	result := run('function set(t) { document.title = t; } set("Hi");', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].value == 'Hi'
}
