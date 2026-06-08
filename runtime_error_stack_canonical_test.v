module veloscript_core

fn test_runtime_error_instance_message_is_non_enumerable_and_no_own_stack() {
	source := 'var err = new Error("msg"); var md = Object.getOwnPropertyDescriptor(err, "message"); JSON.stringify(err) + ":" + Object.prototype.hasOwnProperty.call(err, "name") + ":" + Object.prototype.hasOwnProperty.call(err, "stack") + ":" + md.value + ":" + md.enumerable + ":" + md.writable + ":" + md.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '{}:false:false:msg:false:true:true'
}

fn test_runtime_error_stack_setter_creates_receiver_data_property() {
	source := 'var set = Object.getOwnPropertyDescriptor(Error.prototype, "stack").set; var plain = {}; set.call(plain, "plain"); var arr = []; set.call(arr, "array"); var fn = function () {}; set.call(fn, "function"); var fake = Object.create(Error.prototype); set.call(fake, "fake"); [plain, arr, fn, fake].map(function (o) { var d = Object.getOwnPropertyDescriptor(o, "stack"); return d.value + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable; }).join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'plain:true:true:true|array:true:true:true|function:true:true:true|fake:true:true:true'
}

fn test_runtime_error_stack_setter_preserves_existing_data_descriptor() {
	source := 'var set = Object.getOwnPropertyDescriptor(Error.prototype, "stack").set; var err = new Error("msg"); Object.defineProperty(err, "stack", { value: "old", writable: true, enumerable: false, configurable: false }); set.call(err, "new"); var d = Object.getOwnPropertyDescriptor(err, "stack"); d.value + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'new:true:false:false'
}

fn test_runtime_error_stack_setter_uses_own_accessor_or_throws() {
	source := 'var set = Object.getOwnPropertyDescriptor(Error.prototype, "stack").set; var observed = ""; var withSetter = new Error("msg"); Object.defineProperty(withSetter, "stack", { get: function () { return observed; }, set: function (v) { observed = v; }, configurable: true }); set.call(withSetter, "sentinel"); var withoutSetter = new Error("msg"); Object.defineProperty(withoutSetter, "stack", { get: function () { return "getter-only"; }, configurable: true }); var caught = ""; try { set.call(withoutSetter, "x"); } catch (e) { caught = e.name; } observed + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'sentinel:TypeError'
}

fn test_runtime_error_stack_setter_proxy_traps_are_observable() {
	source := 'var set = Object.getOwnPropertyDescriptor(Error.prototype, "stack").set; var log = ""; var target = {}; var p = new Proxy(target, { getOwnPropertyDescriptor: function (t, k) { log += "g:" + k + ";"; return Object.getOwnPropertyDescriptor(t, k); }, defineProperty: function (t, k, d) { log += "d:" + k + ":" + d.value + ":" + d.enumerable + ";"; return Reflect.defineProperty(t, k, d); } }); set.call(p, "sentinel"); log + target.stack;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'g:stack;d:stack:sentinel:true;sentinel'
}

fn test_runtime_error_stack_setter_proxy_trap_abrupts_propagate() {
	source := 'var set = Object.getOwnPropertyDescriptor(Error.prototype, "stack").set; function Sentinel() {} var pA = new Proxy({}, { getOwnPropertyDescriptor: function () { throw new Sentinel(); } }); assert.throws(Sentinel, function () { set.call(pA, "v"); }); var pB = new Proxy({}, { defineProperty: function () { throw new Sentinel(); } }); assert.throws(Sentinel, function () { set.call(pB, "v"); }); var pC = new Proxy({ stack: "old" }, { set: function () { throw new Sentinel(); } }); assert.throws(Sentinel, function () { set.call(pC, "v"); }); "ok";'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == 'ok'
}

fn test_runtime_error_stack_setter_only_blocks_error_prototype_home() {
	source := 'var set = Object.getOwnPropertyDescriptor(Error.prototype, "stack").set; set.call(TypeError.prototype, "sentinel"); var d = Object.getOwnPropertyDescriptor(TypeError.prototype, "stack"); var out = d.value + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable; delete TypeError.prototype.stack; var caught = ""; try { set.call(Error.prototype, "x"); } catch (e) { caught = e.name; } out + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'sentinel:true:true:true:TypeError'
}
