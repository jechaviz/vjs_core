module veloscript_core

fn test_runtime_other_realm_eval_async_generator_function_constructor() {
	source := 'var other = $262.createRealm().global; var fn = other.eval("(0, async function* () {})"); var AGF = Object.getPrototypeOf(fn).constructor; (typeof other.eval) + ":" + AGF.name + ":" + (fn instanceof AGF) + ":" + (Object.getPrototypeOf(fn) === AGF.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:AsyncGeneratorFunction:true:true'
}

fn test_runtime_async_generator_reflect_construct_uses_cross_realm_prototypes() {
	source := 'var realmA = $262.createRealm().global; realmA.calls = 0; var aAGF = realmA.eval("(async function* () {})").constructor; var aAGP = Object.getPrototypeOf(realmA.eval("(async function* () {})").prototype); var realmB = $262.createRealm().global; var bAGF = realmB.eval("(async function* () {})").constructor; var newTarget = new realmB.Function(); newTarget.prototype = null; var fn = Reflect.construct(aAGF, ["calls += 1;"], newTarget); var gen = fn(); gen.next(); (Object.getPrototypeOf(fn) === bAGF.prototype) + ":" + (Object.getPrototypeOf(fn.prototype) === aAGP) + ":" + (gen instanceof realmA.Object) + ":" + realmA.calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:1'
}
