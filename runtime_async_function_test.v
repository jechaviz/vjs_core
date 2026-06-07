module veloscript_core

fn test_runtime_async_function_constructor_surface() {
	source := 'var AF = Object.getPrototypeOf(async function () {}).constructor; var fn = AF("a,b", "return await Promise.resolve(a + b);"); var out = ""; fn(2, 3).then(v => { out = v; }); AF.name + ":" + AF.length + ":" + fn.name + ":" + fn.length + ":" + typeof fn.prototype + ":" + out + ":" + (fn instanceof AF);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'AsyncFunction:1:anonymous:2:undefined:5:true'
}

fn test_runtime_async_function_prototype_metadata() {
	source := 'async function foo() {} var AF = Object.getPrototypeOf(foo).constructor; var p = AF.prototype; var cd = Object.getOwnPropertyDescriptor(p, "constructor"); var tag = Object.getOwnPropertyDescriptor(p, Symbol.toStringTag); (Object.getPrototypeOf(AF) === Function) + ":" + (Object.getPrototypeOf(p) === Function.prototype) + ":" + (foo instanceof Function) + ":" + (p.constructor === AF) + ":" + cd.writable + ":" + cd.enumerable + ":" + cd.configurable + ":" + tag.value + ":" + tag.writable + ":" + tag.enumerable + ":" + tag.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true:false:false:true:AsyncFunction:false:false:true'
}

fn test_runtime_async_function_instances_are_not_constructors() {
	source := 'async function foo(a, b) {} var caught = ""; try { new foo(); } catch (e) { caught = e.name; } var desc = Object.getOwnPropertyDescriptor(foo, "name"); caught + ":" + foo.name + ":" + foo.length + ":" + foo.hasOwnProperty("prototype") + ":" + desc.writable + ":" + desc.enumerable + ":" + desc.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:foo:2:false:false:false:true'
}

fn test_runtime_async_function_reflect_construct_uses_new_target_realm() {
	source := 'var AF = Object.getPrototypeOf(async function () {}).constructor; var other = $262.createRealm().global; var OtherAF = Object.getPrototypeOf(other.eval("(0, async function () {})")).constructor; var newTarget = new other.Function(); newTarget.prototype = null; var fn = Reflect.construct(AF, [], newTarget); Object.getPrototypeOf(fn) === OtherAF.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_async_function_constructor_uses_runtime_to_string() {
	source := 'var AF = Object.getPrototypeOf(async function () {}).constructor; var calls = []; var param = { toString: function(){ calls.push("param"); return "x"; } }; var body = { toString: function(){ calls.push("body"); return "return x + 1;"; } }; var symbol = ""; try { AF(Symbol("x"), ""); } catch (e) { symbol = e.name; } var fn = AF(param, body); var out = ""; fn(4).then(function(v){ out = v; }); calls.join(",") + ":" + out + ":" + symbol;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'param,body:5:TypeError'
}

fn test_runtime_async_function_constructor_preserves_to_string_source() {
	source := 'var AF = Object.getPrototypeOf(async function () {}).constructor; var fn = AF("a", " /* a */ b, c /* b */ //", "/* c */ ; /* d */ //"); fn.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'async function anonymous(a, /* a */ b, c /* b */ //\n) {\n/* c */ ; /* d */ //\n}'
}
