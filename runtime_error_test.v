module veloscript_core

fn test_runtime_error_constructor_message_and_to_string() {
	result := run('var err = new Error("boom"); err.name + ":" + err.message + ":" + err.toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'Error:boom:Error: boom'
}

fn test_runtime_error_call_without_new() {
	result := run('var err = Error("boom"); err.name + ":" + err.message;', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'Error:boom'
}

fn test_runtime_error_message_uses_js_tostring() {
	result := run('var out = ""; try { Error(Symbol()); } catch (e) { out = e.name + ":" + (e.constructor === TypeError) + ":" + Object.hasOwn(e, "constructor"); } out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:true:false'
}

fn test_runtime_error_to_string_omits_empty_name_separator() {
	result := run('var err = new Error("boom"); err.name = ""; err.toString();', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'boom'
}

fn test_runtime_throw_new_error_catch_message() {
	result := run('try { throw new Error("bad"); } catch (err) { err.message; }', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.value.display() == 'bad'
}

fn test_runtime_error_instanceof() {
	result := run('new Error("bad") instanceof Error;', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true'
}

fn test_runtime_error_constructor_cause_option() {
	result := run('var root = new Error("root"); var err = new Error("outer", {cause: root}); err.message + ":" + err.cause.message + ":" + Object.hasOwn(err, "cause") + ":" + Object.keys(err).join(",") + ":" + Object.getOwnPropertyNames(err).join(",");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'outer:root:true::message,cause'
}

fn test_runtime_error_call_cause_option() {
	result := run('var err = Error("outer", {cause: "inner"}); err.message + ":" + err.cause + ":" + Object.hasOwn(err, "cause");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'outer:inner:true'
}

fn test_runtime_error_constructor_cause_option_uses_has_property() {
	result := run('var options = Object.create({cause: "root"}); var err = new Error("outer", options); err.cause + ":" + Object.hasOwn(err, "cause");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'root:true'
}

fn test_runtime_native_error_constructors() {
	result := run('var e = new TypeError("bad", {cause: "root"}); var r = RangeError("wide"); e.name + ":" + e.message + ":" + e.cause + ":" + (e instanceof TypeError) + ":" + (e instanceof Error) + ":" + r.name + ":" + r.message + ":" + typeof URIError;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:bad:root:true:true:RangeError:wide:function'
}

fn test_runtime_native_error_instances_use_error_builtin_tag() {
	source := 'Object.prototype.toString.call(new EvalError) + ":" + Object.prototype.toString.call(new TypeError) + ":" + Object.prototype.toString.call(new AggregateError([])) + ":" + new EvalError().name;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '[object Error]:[object Error]:[object Error]:EvalError'
}

fn test_runtime_error_is_error_static() {
	result := run('var e = new Error("boom"); var t = new TypeError("bad"); var fake = {name: "Error", message: "fake"}; var detached = Error.isError; detached(e) + ":" + Error.isError(t) + ":" + Error.isError(fake) + ":" + Error.isError("bad") + ":" + typeof Error.isError + ":" + Object.getOwnPropertyNames(Error).includes("isError");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:false:false:function:true'
}

fn test_runtime_error_prototype_surface_and_stack_accessor() {
	source := 'var pd = Object.getOwnPropertyDescriptor(Error, "prototype"); var cd = Object.getOwnPropertyDescriptor(Error.prototype, "constructor"); var md = Object.getOwnPropertyDescriptor(Error.prototype, "message"); var nd = Object.getOwnPropertyDescriptor(Error.prototype, "name"); var sd = Object.getOwnPropertyDescriptor(Error.prototype, "stack"); var err = new Error("msg"); var plain = {}; [pd.writable, pd.configurable, Object.prototype.isPrototypeOf(Error.prototype), Object.prototype.toString.call(Error.prototype), cd.value === Error, cd.enumerable, cd.configurable, md.value, nd.value, typeof sd.get, sd.get.name, sd.get.length, sd.set.name, sd.set.length, typeof sd.get.call(err), typeof sd.get.call(plain), typeof Error.prototype.stack].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:false:true:[object Object]:true:false:true::Error:function:get stack:0:set stack:1:string:undefined:undefined'
}

fn test_runtime_error_constructor_prototype_delete_result() {
	source := 'var proto = Error.prototype; var desc = Object.getOwnPropertyDescriptor(Error, "prototype"); var deleted = delete Error.prototype; [desc.writable, desc.configurable, deleted, Error.prototype === proto].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'false:false:false:true'
}

fn test_runtime_error_constructor_prototype_strict_delete_argument_abrupts() {
	source := '"use strict"; function sameValue(a, b) { return "called"; } var proto = Error.prototype; var seen = ""; try { sameValue(delete Error.prototype, false); } catch (e) { seen = e.name + ":" + (e instanceof TypeError); } seen + ":" + (Error.prototype === proto);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:true:true'
}

fn test_runtime_error_cause_abrupts_and_order() {
	source := 'function Test262Error() { this.name = "Test262Error"; } var order = []; var ok = ""; var hasErr = ""; var getErr = ""; try { new Error({ toString: function() { order.push("toString"); return "m"; } }, { get cause() { order.push("cause"); return 1; } }); } catch (e) { ok = e.name; } try { new Error("m", new Proxy({}, { has: function(t, p) { if (p === "cause") throw new Test262Error(); return false; } })); } catch (e) { hasErr = e.name; } try { new Error("m", { get cause() { throw new Test262Error(); } }); } catch (e) { getErr = e.name; } order.join(",") + ":" + ok + ":" + hasErr + ":" + getErr;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'toString,cause::Test262Error:Test262Error'
}

fn test_runtime_error_realm_new_target_and_subclass_keep_error_data() {
	source := 'var other = $262.createRealm().global; var C = new other.Function(); C.prototype = null; var reflected = Reflect.construct(Error, [], C); class MyError extends Error {} var sub = new MyError("x"); var getA = Object.getOwnPropertyDescriptor(Error.prototype, "stack").get; var getB = Object.getOwnPropertyDescriptor(other.Error.prototype, "stack").get; [Object.getPrototypeOf(reflected) === other.Error.prototype, Error.isError(sub), Error.isError(new other.Error()), Error.prototype !== other.Error.prototype, getA !== getB, typeof getA.call(new other.Error()), typeof getA.call(other.Error.prototype)].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true:true:string:undefined'
}

fn test_runtime_error_is_error_aggregate_error() {
	result := run('var ok = ""; Promise.any([Promise.reject("a")]).catch(err => { ok = Error.isError(err) + ":" + err.name + ":" + err.errors[0]; }); ok;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:AggregateError:a'
}

fn test_runtime_suppressed_error_constructor() {
	result := run('var root = new Error("root"); var err = new SuppressedError(root, "hidden", "outer"); err.name + ":" + err.message + ":" + err.error.message + ":" + err.suppressed + ":" + Error.isError(err) + ":" + Object.keys(err).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'SuppressedError:outer:root:hidden:true:0'
}

fn test_runtime_suppressed_error_call_and_instanceof() {
	result := run('var err = SuppressedError("e", "s", "m"); typeof SuppressedError + ":" + err.toString() + ":" + (err instanceof SuppressedError) + ":" + (err instanceof Error);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:SuppressedError: m:true:true'
}

fn test_runtime_suppressed_error_metadata_and_reflect_construct() {
	source := 'var custom = {x: 42}; var nt = new Proxy(function(){}, { get(t, p) { return p === "prototype" ? custom : t[p]; } }); var err = Reflect.construct(SuppressedError, [1, 2, 3], nt); var plain = SuppressedError(undefined, undefined, undefined); SuppressedError.length + ":" + SuppressedError.name + ":" + SuppressedError.prototype.name + ":" + (Object.getPrototypeOf(SuppressedError.prototype) === Error.prototype) + ":" + Object.getOwnPropertyNames(err).join("-") + ":" + err.message + ":" + Object.getPrototypeOf(err).x + ":" + Object.prototype.hasOwnProperty.call(plain, "message");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '3:SuppressedError:SuppressedError:true:message-error-suppressed:3:42:false'
}
