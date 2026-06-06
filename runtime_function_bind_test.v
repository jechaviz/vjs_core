module veloscript_core

fn test_runtime_function_bind_preserves_this_and_bound_args() {
	result := run('function add(a, b) { return this.base + a + b; } var bound = add.bind({base: 10}, 2); bound(3);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '15'
}

fn test_runtime_native_function_bind_preserves_bound_args() {
	result := run('var max = Math.max.bind(null, 2, 5); max(3);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_native_constructors_inherit_function_bind() {
	result := run('var n = Number.bind(null)(42); var s = String.bind(null)("hello"); var o = Object.bind(null)(42); n + ":" + s + ":" + (o == 42);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '42:hello:true'
}

fn test_runtime_bound_function_ignores_later_call_this_arg() {
	result := run('function add(a) { return this.base + a; } var bound = add.bind({base: 8}); bound.call({base: 0}, 2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '10'
}

fn test_runtime_function_bind_member_is_readable() {
	result := run('function id(x) { return x; } typeof id.bind + ":" + id.bind.name + ":" + id.bind.length + ":" + Object.keys(id).length + ":" + typeof id.bind(null);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:bind:1:0:function'
}

fn test_runtime_bound_function_exposes_name_and_length() {
	result := run('function sum(a, b, c) { return a + b + c; } var bound = sum.bind(null, 1); bound.name + ":" + bound.length + ":" + Object.keys(bound).length + ":" + Object.getOwnPropertyNames(bound).join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bound sum:2:0:length,name'
}

fn test_runtime_function_bind_rejects_non_callable_targets() {
	source := 'function Foo(){} Foo.prototype = Function.prototype; var f = new Foo(); var a = ""; try { f.bind(); } catch(e) { a = e.name + ":" + (e instanceof TypeError); } var b = ""; try { Function.prototype.bind.call(undefined); } catch(e) { b = e.name + ":" + (e instanceof TypeError); } var c = ""; try { Function.prototype.bind.call(null); } catch(e) { c = e.name + ":" + (e instanceof TypeError); } var d = ""; try { JSON.bind(); } catch(e) { d = e.name + ":" + (e instanceof TypeError); } a + ":" + b + ":" + c + ":" + d;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:true:TypeError:true:TypeError:true:TypeError:true'
}

fn test_runtime_bound_function_caller_and_arguments_are_restricted() {
	source := 'function foo(){} var obj = foo.bind({}); var callerOwn = obj.hasOwnProperty("caller"); var argumentsOwn = obj.hasOwnProperty("arguments"); var callerGet = ""; try { obj.caller; } catch(e) { callerGet = e.name + ":" + (e instanceof TypeError); } var callerSet = ""; try { obj.caller = 12; } catch(e) { callerSet = e.name + ":" + (e instanceof TypeError); } var argumentsGet = ""; try { obj.arguments; } catch(e) { argumentsGet = e.name + ":" + (e instanceof TypeError); } var argumentsSet = ""; try { obj.arguments = 12; } catch(e) { argumentsSet = e.name + ":" + (e instanceof TypeError); } callerOwn + ":" + argumentsOwn + ":" + callerGet + ":" + callerSet + ":" + argumentsGet + ":" + argumentsSet;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:false:TypeError:true:TypeError:true:TypeError:true:TypeError:true'
}

fn test_runtime_bound_function_inherits_function_prototype_accessors() {
	source := 'function foo(){} var obj = foo.bind({}); Object.defineProperty(Function.prototype, "property", { get: function(){ return 12; }, configurable: true }); obj.property;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '12'
}

fn test_runtime_bound_function_constructs_with_bound_args() {
	source := 'var func = function(x, y, z) { var objResult = {}; objResult.returnValue = x + y + z; objResult.returnVerifyResult = arguments[0] === "a" && arguments.length === 3; return objResult; }; var NewFunc = Function.prototype.bind.call(func, {}, "a", "b", "c"); var newInstance = new NewFunc(); newInstance.returnValue + ":" + newInstance.returnVerifyResult;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'abc:true'
}

fn test_runtime_reflect_construct_bound_function_uses_supplied_new_target() {
	source := 'function Box(x) { this.x = x; } function Other() {} var Bound = Box.bind(null, 7); var out = Reflect.construct(Bound, [], Other); out.x + ":" + (out instanceof Other) + ":" + (out instanceof Box);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '7:true:false'
}

fn test_runtime_bound_new_target_uses_target_function_realm() {
	source := 'var realm1 = $262.createRealm().global; var realm2 = $262.createRealm().global; var realm3 = $262.createRealm().global; var realm4 = $262.createRealm().global; var newTarget = new realm1.Function(); newTarget.prototype = 1; var boundNewTarget = realm2.Function.prototype.bind.call(newTarget); var boundBoundNewTarget = realm3.Function.prototype.bind.call(boundNewTarget); var object = Reflect.construct(realm4.Object, [], boundBoundNewTarget); var ctor = new realm1.Function(); ctor.prototype = null; var bound = function() {}.bind(); var constructed = Reflect.construct(bound, [], ctor); (object instanceof realm1.Object) + ":" + (Object.getPrototypeOf(object) === realm1.Object.prototype) + ":" + (Object.getPrototypeOf(constructed) === realm1.Object.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_bind_preserves_callable_after_set_prototype_of() {
	source := 'function bar(a, b) {} Object.setPrototypeOf(bar, {length: 42}); delete bar.length; var bound = Function.prototype.bind.call(bar, null, 1); typeof bar + ":" + bound.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:0'
}

fn test_runtime_bound_function_length_uses_to_integer_or_infinity() {
	source := 'function fn() {} Object.defineProperty(fn, "length", {value: 2147483648}); var large = fn.bind().length; Object.defineProperty(fn, "length", {value: Number.MAX_SAFE_INTEGER}); var safe = fn.bind().length; Object.defineProperty(fn, "length", {value: Infinity}); var inf = fn.bind(0, 0).length; Object.defineProperty(fn, "length", {value: 3.66}); var truncated = fn.bind().length; large + ":" + safe + ":" + inf + ":" + truncated;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2147483648:9007199254740991:Infinity:3'
}

fn test_runtime_bound_function_name_uses_observable_string_name() {
	source := 'function fn() {} Object.defineProperty(fn, "name", {value: undefined}); var undef = fn.bind().name; Object.defineProperty(fn, "name", {value: Symbol("s")}); var symbol = fn.bind().name; Object.defineProperty(fn, "name", {get: function(){ throw new RangeError("name"); }}); var caught = ""; try { fn.bind(); } catch (e) { caught = e.name; } undef + ":" + symbol + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'bound :bound :RangeError'
}
