module veloscript_core

fn test_runtime_generator_function_constructor_metadata() {
	source := 'var GF = Object.getPrototypeOf(function* () {}).constructor; var fn = GF("x", "yield x;"); var r = fn(7).next(); GF.name + ":" + GF.length + ":" + fn.name + ":" + fn.length + ":" + typeof fn.prototype + ":" + r.value + ":" + r.done + ":" + (fn instanceof GF) + ":" + (Object.getPrototypeOf(fn) === GF.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'GeneratorFunction:1:anonymous:1:object:7:false:true:true'
}

fn test_runtime_generator_declarations_are_generator_function_instances() {
	source := 'var GF = Object.getPrototypeOf(function* () {}).constructor; function* decl() {} var expr = function* () {}; (decl instanceof GF) + ":" + (expr instanceof GF) + ":" + (Object.getPrototypeOf(decl) === GF.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_generator_function_constructor_preserves_to_string_source() {
	source := 'var GF = Object.getPrototypeOf(function* () {}).constructor; var fn = GF("a", " /* a */ b, c /* b */ //", "/* c */ yield yield; /* d */ //"); fn.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function* anonymous(a, /* a */ b, c /* b */ //\n) {\n/* c */ yield yield; /* d */ //\n}'
}

fn test_runtime_generator_function_instances_are_not_constructible() {
	source := 'var GF = Object.getPrototypeOf(function* () {}).constructor; var fn = GF(""); var name = ""; try { new fn(); } catch (e) { name = e.name; } name;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}

fn test_runtime_generator_function_instances_inherit_restricted_function_accessors() {
	source := 'var GF = Object.getPrototypeOf(function* () {}).constructor; var fn = GF(""); var out = [fn.hasOwnProperty("caller"), fn.hasOwnProperty("arguments")]; for (var key of ["caller", "arguments"]) { try { fn[key]; out.push("get-no"); } catch (e) { out.push("get-" + e.name); } try { fn[key] = 1; out.push("set-no"); } catch (e) { out.push("set-" + e.name); } } out.join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:false:get-TypeError:set-TypeError:get-TypeError:set-TypeError'
}

fn test_runtime_generator_prototype_methods_use_receiver_slot() {
	source := 'var GF = Object.getPrototypeOf(function* () {}).constructor; var fn = GF("yield 1;"); var it = fn(); var protoNext = Object.getPrototypeOf(Object.getPrototypeOf(it)).next; var r = protoNext.call(it); (Object.getPrototypeOf(fn.prototype) === GF.prototype.prototype) + ":" + r.value + ":" + r.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1:false'
}

fn test_runtime_function_to_string_rejects_non_callable_receivers() {
	source := 'var out = []; try { Function.prototype.toString.call(undefined); } catch (e) { out.push(e.name); } try { Function.prototype.toString.call(null); } catch (e) { out.push(e.name); } try { Function.prototype.toString.call({}); } catch (e) { out.push(e.name); } out.join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:TypeError:TypeError'
}
