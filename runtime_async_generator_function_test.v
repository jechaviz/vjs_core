module veloscript_core

fn test_runtime_async_generator_function_constructor_metadata() {
	source := 'var AGF = Object.getPrototypeOf(async function* () {}).constructor; var fn = AGF("x", "yield x;"); var out = ""; fn(5).next().then(r => { out = (fn instanceof AGF) + ":" + fn.name + ":" + fn.length + ":" + typeof fn.prototype + ":" + r.value + ":" + r.done; }); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:anonymous:1:object:5:false'
}

fn test_runtime_async_generator_declarations_are_async_generator_function_instances() {
	source := 'var AGF = Object.getPrototypeOf(async function* () {}).constructor; async function* decl() {} var expr = async function* () {}; (decl instanceof AGF) + ":" + (expr instanceof AGF) + ":" + AGF.name + ":" + AGF.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:AsyncGeneratorFunction:1'
}

fn test_runtime_async_generator_function_rejects_forbidden_params() {
	source := 'var AGF = Object.getPrototypeOf(async function* () {}).constructor; var caught = ""; try { AGF("x = await 1", ""); } catch (e) { caught += e.name; } try { AGF("x = yield", ""); } catch (e) { caught += ":" + e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'SyntaxError:SyntaxError'
}

fn test_runtime_async_generator_function_prototype_intrinsic_descriptors() {
	source := 'var AGF = Object.getPrototypeOf(async function* () {}).constructor; var p = AGF.prototype; var c = Object.getOwnPropertyDescriptor(p, "constructor"); var tag = Object.getOwnPropertyDescriptor(p, Symbol.toStringTag); var proto = Object.getOwnPropertyDescriptor(p, "prototype"); (p.constructor === AGF) + ":" + c.writable + ":" + c.enumerable + ":" + c.configurable + ":" + tag.value + ":" + tag.writable + ":" + tag.enumerable + ":" + tag.configurable + ":" + proto.writable + ":" + proto.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:false:false:true:AsyncGeneratorFunction:false:false:true:false:true'
}

fn test_runtime_async_generator_function_reflect_constructible() {
	source := 'var AGF = Function("return (async function* () {}).constructor")(); var direct = Object.getPrototypeOf(async function* () {}).constructor; var reflected = "ok"; try { Reflect.construct(function () {}, [], AGF); } catch (e) { reflected = e.name; } var fn = new AGF(); reflected + ":" + (AGF === direct) + ":" + typeof fn + ":" + (Object.getPrototypeOf(fn) === AGF.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ok:true:function:true'
}

fn test_runtime_async_generator_function_test262_is_constructor_helper() {
	source := 'function isConstructor(f) { if (typeof f !== "function") { throw new Error("non-function"); } try { Reflect.construct(function(){}, [], f); } catch (e) { return false; } return true; } var AGF = Function("return (async function* () {}).constructor")(); isConstructor(AGF);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_test262_well_known_intrinsic_async_generator_function() {
	source := 'function isConstructor(f) { if (typeof f !== "function") { throw new Error("non-function"); } try { Reflect.construct(function(){}, [], f); } catch (e) { return false; } return true; } var AGF = getWellKnownIntrinsicObject("%AsyncGeneratorFunction%"); isConstructor(AGF) + ":" + AGF.name + ":" + AGF.length;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok
	assert result.value.display() == 'true:AsyncGeneratorFunction:1'
}

fn test_runtime_async_generator_function_constructor_uses_runtime_to_string() {
	source := 'var AGF = Object.getPrototypeOf(async function* () {}).constructor; var calls = []; var param = { toString: function(){ calls.push("param"); return "x"; } }; var body = { toString: function(){ calls.push("body"); return "yield x + 1;"; } }; var symbol = ""; try { AGF(Symbol("x"), ""); } catch (e) { symbol = e.name; } var fn = AGF(param, body); var out = ""; fn(4).next().then(function(r){ out = r.value + ":" + r.done; }); calls.join(",") + ":" + out + ":" + symbol;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'param,body:5:false:TypeError'
}

fn test_runtime_async_generator_function_constructor_preserves_to_string_source() {
	source := 'var AGF = Object.getPrototypeOf(async function* () {}).constructor; var fn = AGF("a", " /* a */ b, c /* b */ //", "/* c */ ; /* d */ //"); fn.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'async function* anonymous(a, /* a */ b, c /* b */ //\n) {\n/* c */ ; /* d */ //\n}'
}
