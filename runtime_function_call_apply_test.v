module veloscript_core

fn test_runtime_function_call_uses_explicit_this_and_args() {
	result := run('function add(a, b) { return this.base + a + b; } add.call({base: 1}, 2, 3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_function_apply_uses_array_args() {
	result := run('function add(a, b) { return this.base + a + b; } add.apply({base: 4}, [2, 3]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '9'
}

fn test_runtime_function_apply_uses_array_like_args_seed() {
	result := run('function pair(a, b) { return a + "-" + b; } var args = {length: 2}; args[0] = "x"; args[1] = "y"; pair.apply(null, args);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'x-y'
}

fn test_runtime_function_apply_creates_argument_list_like_spec() {
	source := 'function Test262Error(){ this.name = "Test262Error"; } var primitive = ""; try { (function(){}).apply(null, true); } catch(e) { primitive = e.name + ":" + (e instanceof TypeError); } var lengthErr = ""; try { (function(){}).apply(null, { get length(){ throw new Test262Error(); } }); } catch(e) { lengthErr = e.name; } var indexErr = ""; try { (function(){}).apply(null, { length: 2, 0: 0, get 1(){ throw new Test262Error(); } }); } catch(e) { indexErr = e.name; } primitive + ":" + lengthErr + ":" + indexErr;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:true:Test262Error:Test262Error'
}

fn test_runtime_native_functions_support_call_and_apply() {
	result := run('Math.max.call(null, 1, 5, 3) + ":" + Number.parseInt.apply(null, ["42px"]);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5:42'
}

fn test_runtime_function_call_apply_members_are_readable() {
	result := run('function add(a) { return a; } typeof add.call + ":" + typeof Math.max.apply + ":" + Object.keys(add).length + ":" + add.apply(null, null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:0:undefined'
}

fn test_runtime_function_to_string_seed() {
	result := run('function add(a,b){return a+b;} var native = Math.max.toString(); typeof add.toString() + ":" + add.toString().includes("function add") + ":" + (native.includes("[native") && native.includes("code]")) + ":" + add.toString.length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'string:true:true:0'
}
