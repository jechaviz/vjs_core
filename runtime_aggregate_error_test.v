module veloscript_core

fn test_runtime_aggregate_error_constructor_fields() {
	result := run('var cause = new Error("root"); var err = new AggregateError(["a", "b"], "outer", {cause: cause}); err.name + ":" + err.message + ":" + err.errors.join("-") + ":" + err.cause.message + ":" + Error.isError(err);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'AggregateError:outer:a-b:root:true'
}

fn test_runtime_aggregate_error_call_and_instanceof() {
	result := run('var err = AggregateError(["x"], "bad"); typeof AggregateError + ":" + err.toString() + ":" + (err instanceof AggregateError) + ":" + (err instanceof Error);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:AggregateError: bad:true:true'
}

fn test_runtime_aggregate_error_message_uses_js_tostring() {
	source := 'var a = ""; try { new AggregateError([], Symbol()); } catch (e) { a = e.name; } var b = ""; try { new AggregateError([], { [Symbol.toPrimitive]() { return Symbol(); } }); } catch (e) { b = e.name; } a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:TypeError'
}

fn test_runtime_aggregate_error_accepts_string_iterable() {
	result := run('var err = new AggregateError("xy"); err.message + ":" + err.errors.join("-") + ":" + Object.getOwnPropertyNames(err).includes("errors");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == ':x-y:true'
}

fn test_runtime_aggregate_error_undefined_message_has_no_own_property() {
	result := run('var explicit = new AggregateError([], undefined); var implicit = new AggregateError([]); Object.prototype.hasOwnProperty.call(explicit, "message") + ":" + Object.prototype.hasOwnProperty.call(implicit, "message") + ":" + explicit.errors.length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'false:false:0'
}

fn test_runtime_aggregate_error_length_descriptor() {
	source := 'var d = Object.getOwnPropertyDescriptor(AggregateError, "length"); d.value + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + Object.hasOwn(AggregateError, "length");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '2:false:false:true:true'
}

fn test_runtime_aggregate_error_prototype_inherits_error_prototype() {
	source := 'Object.getPrototypeOf(AggregateError.prototype) === Error.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_aggregate_error_constructor_inherits_error_constructor() {
	source := 'Object.getPrototypeOf(AggregateError) === Error && AggregateError.isError(new AggregateError([]));'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_aggregate_error_reflect_construct_uses_proxy_new_target_prototype() {
	source := 'var custom = { x: 42 }; var newt = new Proxy(function() {}, { get: function(t, p) { if (p === "prototype") return custom; return t[p]; } }); var obj = Reflect.construct(AggregateError, [[]], newt); (Object.getPrototypeOf(obj) === custom) + ":" + obj.x;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:42'
}

fn test_runtime_aggregate_error_evaluates_message_before_errors_iterator() {
	source := 'var seq = []; var message = { toString: function() { seq.push(1); return ""; } }; var errors = {}; errors[Symbol.iterator] = function() { seq.push(2); return { next: function() { seq.push(3); return { done: true }; } }; }; new AggregateError(errors, message); seq.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1,2,3'
}

fn test_runtime_aggregate_error_iterable_to_list_uses_accessors() {
	source := 'var count = 0; var values = []; var errors = {}; errors[Symbol.iterator] = function() { return { next: function() { count += 1; return { done: count === 3, get value() { values.push(count); } }; } }; }; new AggregateError(errors); count + ":" + values.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:1,2'
}

fn test_runtime_aggregate_error_requires_errors_iterable() {
	source := 'var caught = ""; try { new AggregateError(); } catch (e) { caught = e.name; } caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError'
}
