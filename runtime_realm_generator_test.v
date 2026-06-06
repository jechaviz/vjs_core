module veloscript_core

fn test_runtime_other_realm_eval_generator_function_constructor() {
	source := 'var other = $262.createRealm().global; var fn = other.eval("(0, function* () {})"); var GF = Object.getPrototypeOf(fn).constructor; (typeof other.eval) + ":" + GF.name + ":" + (fn instanceof GF) + ":" + (Object.getPrototypeOf(fn) === GF.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:GeneratorFunction:true:true'
}

fn test_runtime_generator_reflect_construct_uses_cross_realm_prototypes() {
	source := 'var realmA = $262.createRealm().global; realmA.calls = 0; var aGF = realmA.eval("(function* () {})").constructor; var aGP = Object.getPrototypeOf(realmA.eval("(function* () {})").prototype); var realmB = $262.createRealm().global; var bGF = realmB.eval("(function* () {})").constructor; var newTarget = new realmB.Function(); newTarget.prototype = null; var fn = Reflect.construct(aGF, ["calls += 1;"], newTarget); var gen = fn(); gen.next(); (Object.getPrototypeOf(fn) === bGF.prototype) + ":" + (Object.getPrototypeOf(fn.prototype) === aGP) + ":" + (gen instanceof realmA.Object) + ":" + realmA.calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:1'
}
