module veloscript_core

fn test_runtime_closure_accessor_uses_reassigned_array_binding_after_assert_throws() {
	source := 'function assert(value){} assert.throws = function(expected, callback) { try { callback(); } catch (e) { return; } throw new Error("missing throw"); }; function wrapper(f) { f(Float64Array, function(n) { return (new ArrayBuffer(n * Float64Array.BYTES_PER_ELEMENT)).transferToImmutable(); }); } var out = ""; wrapper(function(TA, makeCtorArg) { var calls = []; var custom = new TA(makeCtorArg(2)); var ctor = function(len) { calls.push("construct(" + len + ")"); return custom; }; var mapper = function(value) { calls.push("map " + value); return value; }; var srcArraylike = Object.defineProperty({0: "8", length: 1}, Symbol.iterator, { get: function() { calls.push("get arraylike iterator"); return undefined; } }); assert.throws(TypeError, function() { TA.from.call(ctor, srcArraylike, mapper); }); var firstCalls = calls; calls = []; var srcIterable = Object.defineProperty({}, Symbol.iterator, { get: function() { calls.push("get iterable iterator"); return function() { calls.push("call iterable iterator"); return ["4"][Symbol.iterator](); }; } }); assert.throws(TypeError, function() { TA.from.call(ctor, srcIterable, mapper); }); out = firstCalls.join("|") + "@@" + calls.join("|"); }); out;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'get arraylike iterator|construct(1)@@get iterable iterator|call iterable iterator|construct(1)'
}
