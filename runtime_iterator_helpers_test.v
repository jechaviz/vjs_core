module veloscript_core

fn test_runtime_iterator_from_to_array_and_static_surface() {
	result := run('var values = Iterator.from([1, 2, 3]).toArray(); values.join("-") + ":" + typeof Iterator + ":" + typeof Iterator.from + ":" + Object.getOwnPropertyNames(Iterator).includes("from");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-2-3:function:function:true'
}

fn test_runtime_iterator_constructor_is_abstract_but_reflect_subclassable() {
	source := 'var direct = false; var constructed = false; try { Iterator(); } catch (e) { direct = e.constructor === TypeError; } try { new Iterator(); } catch (e) { constructed = e.constructor === TypeError; } function C() {} C.prototype = null; var reflected = Reflect.construct(Iterator, [], C); direct + ":" + constructed + ":" + (Object.getPrototypeOf(reflected) === Iterator.prototype);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_iterator_reflect_construct_uses_new_target_realm_prototype() {
	source := 'var other = $262.createRealm().global; var C = new other.Function(); C.prototype = undefined; var reflected = Reflect.construct(Iterator, [], C); Object.getPrototypeOf(reflected) === other.Iterator.prototype;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true'
}

fn test_runtime_iterator_from_wraps_direct_iterators_and_forwards_return() {
	source := 'var n = 0; var closed = 0; var iter = { next() { return n < 3 ? { value: n++, done: false } : { done: true }; }, return() { closed++; return { value: 9, done: true }; } }; var wrapped = Iterator.from(iter); var first = wrapped.next().value; var returned = wrapped.return(); var noReturn = Iterator.from({}).return(); first + ":" + returned.value + ":" + returned.done + ":" + closed + ":" + noReturn.value + ":" + noReturn.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:9:true:1:undefined:true'
}

fn test_runtime_iterator_from_result_prototype_chain() {
	source := 'let iter = { next() { return { done: true, value: undefined }; } }; const wrap = Object.getPrototypeOf(Iterator.from(iter)); const helperParent = Object.getPrototypeOf(wrap) === Iterator.prototype; class SubIterator extends Iterator {} const subclassWrap = Object.getPrototypeOf(SubIterator.from(iter)) === wrap; function* g() {} const first = g(); const second = g(); const generatorPrototype = Object.getPrototypeOf(first); const stableGeneratorPrototype = Object.getPrototypeOf(second) === generatorPrototype; const fromSource = Iterator.from(second) === second; const generatorReturned = Object.getPrototypeOf(Iterator.from(g())) === generatorPrototype; helperParent + ":" + subclassWrap + ":" + stableGeneratorPrototype + ":" + fromSource + ":" + generatorReturned;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:true:true'
}

fn test_runtime_iterator_prototype_surface_accessors_and_dispose() {
	source := 'var proto = Iterator.prototype; var ctor = Object.getOwnPropertyDescriptor(proto, "constructor"); var tag = Object.getOwnPropertyDescriptor(proto, Symbol.toStringTag); var disposed = 0; var iter = Object.create(proto); iter.return = function(){ disposed++; return {}; }; iter[Symbol.dispose](); var child = Object.create(proto); child.constructor = 7; child[Symbol.toStringTag] = "ChildIterator"; (ctor.get.call() === Iterator) + ":" + typeof ctor.set + ":" + tag.get.call() + ":" + typeof tag.set + ":" + child.constructor + ":" + child[Symbol.toStringTag] + ":" + disposed + ":" + proto[Symbol.iterator].call(4);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:function:Iterator:function:7:ChildIterator:1:4'
}

fn test_runtime_iterator_concat_sequences_iterables_lazily() {
	source := 'var opened = []; var a = {[Symbol.iterator]() { opened.push("a"); return [1][Symbol.iterator](); }}; var b = {[Symbol.iterator]() { opened.push("b"); return [2, 3][Symbol.iterator](); }}; var it = Iterator.concat(a, b); var first = it.next(); var second = it.next(); first.value + ":" + second.value + ":" + opened.join("-") + ":" + it.toArray().join("-") + ":" + typeof Iterator.concat + ":" + Iterator.concat.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:2:a-b:3:function:0'
}

fn test_runtime_iterator_concat_validates_inputs_before_opening() {
	source := 'var gets = 0; var calls = 0; var first = { get [Symbol.iterator]() { gets++; return function() { calls++; return [1][Symbol.iterator](); }; } }; var caught = ""; try { Iterator.concat(first, null); } catch (e) { caught = e.name; } caught + ":" + gets + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1:0'
}

fn test_runtime_iterator_concat_return_closes_active_inner_only() {
	source := 'var returns = 0; var args = -1; var inner = { next() { return {done: false, value: 1}; }, return() { returns++; args = arguments.length; return {}; } }; var iterable = {[Symbol.iterator]() { return inner; }}; var before = Iterator.concat(iterable); before.return("x"); var it = Iterator.concat(iterable); var first = it.next().value; it.return("ignored"); it.return(); first + ":" + returns + ":" + args + ":" + it.next().done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:0:true'
}

fn test_runtime_iterator_concat_uses_class_accessor_iterator_once() {
	source := 'var gets = 0; var calls = 0; var array = [1, 2, 3]; class CountingIterable { get [Symbol.iterator]() { gets++; return function () { calls++; return array[Symbol.iterator](); }; } } var iter = Iterator.concat(new CountingIterable()); var result = [...iter]; gets + ":" + calls + ":" + result.join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:1-2-3'
}

fn test_runtime_iterator_concat_accepts_primitive_wrapper_iterables() {
	source := 'var desc = { value: function() { return { next: function() { return { done: true, value: undefined }; } }; }, configurable: true }; Object.defineProperty(Boolean.prototype, Symbol.iterator, desc); Object.defineProperty(Number.prototype, Symbol.iterator, desc); Object.defineProperty(Symbol.prototype, Symbol.iterator, desc); var first = Iterator.concat(Object(true), Object(123), Object(Symbol())).next().done; var second = Iterator.concat(Object("xy")).next().value; first + ":" + second;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:x'
}

fn test_runtime_iterator_zip_shortest_longest_and_strict_modes() {
	source := 'var shortest = Array.from(Iterator.zip([[1, 2], ["a"]])).map(x => x.join("")).join("|"); var longest = Array.from(Iterator.zip([[1], ["a", "b"]], {mode: "longest", padding: ["p", "q"]})).map(x => x.join("")).join("|"); var strict = ""; try { Iterator.zip([[1], [2, 3]], {mode: "strict"}).toArray(); } catch (e) { strict = e.name; } shortest + ":" + longest + ":" + strict + ":" + Iterator.zip.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1a:1a|pb:TypeError:1'
}

fn test_runtime_iterator_zip_keyed_returns_null_prototype_objects() {
	source := 'var rows = Array.from(Iterator.zipKeyed({a: [1, 2], b: ["x", "y"]})); var proto = Object.getPrototypeOf(rows[0]) === null; Object.keys(rows[0]).join("-") + ":" + Object.values(rows[1]).join("-") + ":" + proto + ":" + Iterator.zipKeyed.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:2-y:true:1'
}

fn test_runtime_iterator_zip_uses_helper_prototype_shape() {
	source := 'var zipped = Iterator.zip([]); var helper = Iterator.from([]).drop(0); (zipped instanceof Iterator) + ":" + (Object.getPrototypeOf(zipped) === Object.getPrototypeOf(helper));'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_function_constructor_sees_iterator_global() {
	source := 'var proto = Function("return Object.getPrototypeOf(Iterator.from([]).drop(0))")(); typeof proto.next;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function'
}
