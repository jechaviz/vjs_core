module veloscript_core

fn test_runtime_weak_ref_deref_returns_target() {
	result := run('var target = {value: 7}; var ref = new WeakRef(target); ref.deref().value;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '7'
}

fn test_runtime_weak_ref_rejects_primitive_target() {
	result := run('new WeakRef(1);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('WeakRef target must be an object')
}

fn test_runtime_weak_ref_and_finalization_registry_constructor_metadata() {
	result := run('var wl = Object.getOwnPropertyDescriptor(WeakRef, "length"); var wn = Object.getOwnPropertyDescriptor(WeakRef, "name"); var fl = Object.getOwnPropertyDescriptor(FinalizationRegistry, "length"); var fn = Object.getOwnPropertyDescriptor(FinalizationRegistry, "name"); wl.value + ":" + wl.writable + ":" + wn.value + ":" + wn.writable + ":" + fl.value + ":" + fl.writable + ":" + fn.value + ":" + fn.writable;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:false:WeakRef:false:1:false:FinalizationRegistry:false'
}

fn test_runtime_weak_ref_and_finalization_registry_require_new() {
	result := run('var weakCaught = false; try { WeakRef({}); } catch (e) { weakCaught = e.constructor === TypeError; } var registryCaught = false; try { FinalizationRegistry(function () {}); } catch (e) { registryCaught = e.constructor === TypeError; } weakCaught + ":" + registryCaught;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_weak_ref_constructor_hides_internal_slots() {
	result := run('var target = {}; var ref = new WeakRef(target); Object.getOwnPropertyNames(ref).length + ":" + Object.getOwnPropertySymbols(ref).length + ":" + (Object.getPrototypeOf(ref) === WeakRef.prototype) + ":" + (ref.deref() === target);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:0:true:true'
}

fn test_runtime_weak_ref_prototype_deref_accepts_call_receiver() {
	result := run('var target = {value: 11}; var ref = new WeakRef(target); WeakRef.prototype.deref.call(ref) === target;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_weak_ref_accepts_non_registered_symbol_targets() {
	result := run('var target = Symbol("target"); var ref = new WeakRef(target); ref.deref() === target;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_weak_ref_reflect_construct_stops_on_new_target_prototype_abrupt() {
	result := run('var calls = 0; var newTarget = function() {}.bind(null); Object.defineProperty(newTarget, "prototype", {get: function() { calls += 1; throw 99; }}); var caught = false; try { Reflect.construct(WeakRef, [{}], newTarget); } catch (e) { caught = e === 99; } caught + ":" + calls;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1'
}

fn test_runtime_finalization_registry_register_unregister_seed() {
	result := run('var token = {}; var target = {}; var registry = new FinalizationRegistry(function () {}); registry.register(target, "held", token); registry.unregister(token);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_finalization_registry_rejects_non_callable_cleanup() {
	result := run('new FinalizationRegistry(1);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('cleanup callback must be a function')
}

fn test_runtime_finalization_registry_rejects_primitive_target() {
	result := run('var registry = new FinalizationRegistry(function () {}); registry.register(1, "held");',
		empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('FinalizationRegistry target key must be an object')
}

fn test_runtime_finalization_registry_constructor_hides_internal_slots() {
	result := run('var registry = new FinalizationRegistry(function () {}); Object.getOwnPropertyNames(registry).length + ":" + Object.getOwnPropertySymbols(registry).length + ":" + (Object.getPrototypeOf(registry) === FinalizationRegistry.prototype);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0:0:true'
}

fn test_runtime_weak_ref_reflect_construct_uses_other_realm_default_prototypes() {
	result := run('var other = $262.createRealm().global; var weakNewTarget = new other.Function(); weakNewTarget.prototype = undefined; var ref = Reflect.construct(WeakRef, [{}], weakNewTarget); var registryNewTarget = new other.Function(); registryNewTarget.prototype = undefined; var registry = Reflect.construct(FinalizationRegistry, [function () {}], registryNewTarget); (Object.getPrototypeOf(ref) === other.WeakRef.prototype) + ":" + (Object.getPrototypeOf(registry) === other.FinalizationRegistry.prototype);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_finalization_registry_register_allows_missing_held_value() {
	result := run('var registry = new FinalizationRegistry(function () {}); var target = {}; registry.register(target) === undefined;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_finalization_registry_register_supports_prototype_call() {
	result := run('var registry = new FinalizationRegistry(function () {}); var target = {}; var register = FinalizationRegistry.prototype.register; register.call(registry, target) === undefined;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_finalization_registry_prototype_method_descriptors_are_own() {
	source := 'var rd = Object.getOwnPropertyDescriptor(FinalizationRegistry.prototype, "register"); var ud = Object.getOwnPropertyDescriptor(FinalizationRegistry.prototype, "unregister"); Object.hasOwn(FinalizationRegistry.prototype, "register") + ":" + rd.writable + ":" + rd.enumerable + ":" + rd.configurable + ":" + Object.hasOwn(FinalizationRegistry.prototype, "unregister") + ":" + ud.writable + ":" + ud.enumerable + ":" + ud.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:false:true:true:true:false:true'
}

fn test_runtime_finalization_registry_unregister_call_updates_receiver() {
	source := 'var unregister = FinalizationRegistry.prototype.unregister; var registry = new FinalizationRegistry(function () {}); var target1 = {}; var target2 = {}; var target3 = {}; var token1 = {}; var token2 = {}; registry.register(target1, undefined, token1); registry.register(target2, undefined, token2); registry.register(target3, undefined, token2); [unregister.call(registry, token1), unregister.call(registry, token1), unregister.call(registry, token2), unregister.call(registry, token2)].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:false:true:false'
}

fn test_runtime_finalization_registry_rejects_same_target_and_held_value() {
	result := run('var registry = new FinalizationRegistry(function () {}); var target = {}; registry.register(target, target);',
		empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('target and held value must differ')
}

fn test_runtime_finalization_registry_errors_do_not_rewrite_receiver_after_assert_like_calls() {
	result := run('var assert = {}; assert.throws = function(expectedErrorConstructor, func) { var expectedName; var actualName; try { func(); } catch (thrown) { if (thrown.constructor !== expectedErrorConstructor) { throw new Error("wrong"); } return; } throw new Error("none"); }; var registry = new FinalizationRegistry(function () {}); var target = {}; assert.throws(TypeError, () => registry.register(target, target)); var symbolTarget = Symbol("target"); assert.throws(TypeError, () => registry.register(symbolTarget, symbolTarget)); assert.throws(TypeError, () => registry.register(Symbol.hasInstance, Symbol.hasInstance)); Object.prototype.toString.call(registry);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '[object FinalizationRegistry]'
}

fn test_runtime_finalization_registry_unregister_rejects_invalid_tokens() {
	result := run('var registry = new FinalizationRegistry(function () {}); var caughtUndefined = false; try { registry.unregister(undefined); } catch (e) { caughtUndefined = true; } var caughtRegisteredSymbol = false; try { registry.unregister(Symbol.for("token")); } catch (e) { caughtRegisteredSymbol = true; } caughtUndefined + ":" + caughtRegisteredSymbol;',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true'
}

fn test_runtime_finalization_registry_supports_symbol_unregister_tokens() {
	result := run('var registry = new FinalizationRegistry(function () {}); var target = {}; var token = Symbol("token"); registry.register(target, undefined, token); registry.unregister(token);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}
