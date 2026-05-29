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

fn test_runtime_iterator_zip_keyed_observes_descriptor_changes() {
	source := 'var log = []; var iterables = Object.create(null, { b: { enumerable: true, get() { log.push("b"); Object.defineProperty(iterables, "c", { enumerable: false }); return ["B"]; } }, c: { enumerable: true, configurable: true, get() { throw new Error("c"); } }, d: { enumerable: true, get() { log.push("d"); Object.defineProperty(iterables, "e", { enumerable: true }); return ["D"]; } }, e: { enumerable: false, configurable: true, get() { log.push("e"); return ["E"]; } } }); var rows = Array.from(Iterator.zipKeyed(iterables)); log.join("") + ":" + Object.keys(rows[0]).join("") + ":" + Object.values(rows[0]).join("");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bde:bde:BDE'
}

fn test_runtime_iterator_zip_return_reentrant_next_after_suspended_start_is_done() {
	source := 'var calls = 0; var inner = ""; var it; var underlying = { next(){ throw new Error("next"); }, return(){ calls++; var r = it.next(); inner = (r.value === undefined) + ":" + r.done; return {}; } }; it = Iterator.zipKeyed({ a: underlying }); var out = it.return(); calls + ":" + inner + ":" + (out.value === undefined) + ":" + out.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:true:true:true:true'
}

fn test_runtime_iterator_zip_return_reentrant_return_after_suspended_start_is_done() {
	source := 'var calls = 0; var inner = ""; var it; var underlying = { next(){ throw new Error("next"); }, return(){ calls++; var r = it.return(); inner = (r.value === undefined) + ":" + r.done; return {}; } }; it = Iterator.zipKeyed({ a: underlying }); var out = it.return(); calls + ":" + inner + ":" + (out.value === undefined) + ":" + out.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:true:true:true:true'
}

fn test_runtime_iterator_zip_keyed_padding_gets_without_has_trap() {
	source := 'var log = []; var padding = new Proxy({ a: "pa" }, { has(){ log.push("has"); return true; }, get(target, key, receiver){ log.push(key); return Reflect.get(target, key, receiver); } }); Iterator.zipKeyed({ a: [], b: [] }, { mode: "longest", padding: padding }); log.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a,b'
}

fn test_runtime_iterator_zip_keyed_padding_abrupt_get_closes_all_iterators() {
	source := 'var log = []; var first = { next(){ log.push("first next"); }, return(){ log.push("first return"); throw new Error("ignored first"); } }; var second = { next(){ log.push("second next"); }, return(){ log.push("second return"); throw new Error("ignored second"); } }; var third = { next(){ log.push("third next"); }, return(){ log.push("third return"); throw new Error("ignored third"); } }; var padding = { get first(){ log.push("padding first"); }, get second(){ log.push("padding second"); throw new Error("boom"); }, get third(){ log.push("padding third"); } }; var caught = ""; try { Iterator.zipKeyed({ first: first, second: second, third: third }, { mode: "longest", padding: padding }); } catch (e) { caught = e.message; } log.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'padding first,padding second,third return,second return,first return:boom'
}

fn test_runtime_iterator_zip_return_reentrant_next_after_yield_throws() {
	source := 'var calls = 0; var caught = ""; var it; var underlying = { next(){ return { value: 123, done: false }; }, return(){ calls++; try { it.next(); } catch (e) { caught = e.name; } return {}; } }; it = Iterator.zipKeyed({ a: underlying }); var first = it.next(); var out = it.return(); first.value.a + ":" + first.done + ":" + caught + ":" + calls + ":" + out.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '123:false:TypeError:1:true'
}

fn test_runtime_iterator_zip_return_reentrant_return_after_yield_throws() {
	source := 'var calls = 0; var caught = ""; var it; var underlying = { next(){ return { value: 123, done: false }; }, return(){ calls++; try { it.return(); } catch (e) { caught = e.name; } return {}; } }; it = Iterator.zipKeyed({ a: underlying }); var first = it.next(); var out = it.return(); first.value.a + ":" + first.done + ":" + caught + ":" + calls + ":" + out.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '123:false:TypeError:1:true'
}

fn test_runtime_iterator_zip_flattenable_abrupt_closes_entries_and_outer_iterator() {
	source := 'var log = []; var first = { next(){}, return(){ log.push("first"); throw new Error("ignored first"); } }; var second = { next(){}, return(){ log.push("second"); throw new Error("ignored second"); } }; var items = [first, second, { get next(){ throw new Error("boom"); } }]; var iter = items.values(); var outer = { [Symbol.iterator](){ return this; }, next(){ log.push("next"); return iter.next(); }, return(){ log.push("outer"); throw new Error("ignored outer"); } }; var caught = ""; try { Iterator.zip(outer); } catch (e) { caught = e.message; } log.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'next,next,next,second,first,outer:boom'
}

fn test_runtime_iterator_zip_padding_step_abrupt_closes_entries() {
	source := 'var log = []; var first = { next(){}, return(){ log.push("first"); throw new Error("ignored first"); } }; var second = { next(){}, return(){ log.push("second"); throw new Error("ignored second"); } }; var padding = { [Symbol.iterator](){ return this; }, next(){ throw new Error("boom"); }, return(){ log.push("padding return"); } }; var caught = ""; try { Iterator.zip([first, second], { mode: "longest", padding: padding }); } catch (e) { caught = e.message; } log.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'second,first:boom'
}

fn test_runtime_iterator_zip_padding_close_abrupt_closes_entries_after_padding() {
	source := 'var log = []; var first = { next(){}, return(){ log.push("first"); throw new Error("ignored first"); } }; var second = { next(){}, return(){ log.push("second"); throw new Error("ignored second"); } }; var padding = { [Symbol.iterator](){ return this; }, next(){ return { value: "p", done: false }; }, return(){ log.push("padding"); throw new Error("boom"); } }; var caught = ""; try { Iterator.zip([first, second], { mode: "longest", padding: padding }); } catch (e) { caught = e.message; } log.join(",") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'padding,second,first:boom'
}

fn test_runtime_iterator_zip_padding_exhaustion_does_not_close_padding_iterator() {
	source := 'var log = []; var padding = { [Symbol.iterator](){ log.push("iterator"); return this; }, next(){ log.push("next"); return { done: true }; }, return(){ log.push("return"); return {}; } }; Iterator.zip([[]], { mode: "longest", padding: padding }); log.join(",");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'iterator,next'
}

fn test_runtime_iterator_map_filter_take_chain() {
	result := run('Iterator.from([1, 2, 3, 4]).map(x => x * 2).filter(x => x > 4).take(2).toArray().join("-");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6-8'
}

fn test_runtime_iterator_map_reentrant_next_throws() {
	source := 'var loopCount = 0; function* g() { while (true) { loopCount++; yield; } } var enterCount = 0; var iter; function mapper() { enterCount++; iter.next(); } iter = g().map(mapper); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + loopCount + ":" + enterCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1:1'
}

fn test_runtime_iterator_filter_reentrant_next_throws() {
	source := 'var loopCount = 0; function* g() { while (true) { loopCount++; yield loopCount; } } var enterCount = 0; var iter; function predicate() { enterCount++; iter.next(); return true; } iter = g().filter(predicate); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + loopCount + ":" + enterCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1:1'
}

fn test_runtime_iterator_take_reentrant_next_throws() {
	source := 'var enterCount = 0; class TestIterator extends Iterator { next() { enterCount++; iter.next(); return { done: false, value: 1 }; } } var iter = new TestIterator().take(2); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + enterCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_iterator_drop_reentrant_next_throws() {
	source := 'var enterCount = 0; class TestIterator extends Iterator { next() { enterCount++; iter.next(); return { done: false, value: 1 }; } } var iter = new TestIterator().drop(1); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + enterCount;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_iterator_from_consumes_generator() {
	result := run('function* gen() { yield "a"; yield "b"; } Iterator.from(gen()).toArray().join("");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ab'
}

fn test_runtime_iterator_prototype_to_array_is_global_surface_method() {
	result := run('(typeof Iterator.prototype.toArray) + ":" + Object.getOwnPropertyNames(Iterator.prototype).includes("toArray") + ":" + (Object.getPrototypeOf(Iterator.prototype.toArray) === Function.prototype);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:true:true'
}

fn test_runtime_iterator_prototype_to_array_is_inherited_by_generators() {
	source := 'function* gen() { yield 2; yield 1; } var iter = gen(); Iterator.prototype.toArray.call(iter).join("-") + ":" + gen().toArray().join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-1:2-1'
}

fn test_runtime_iterator_subclass_inherits_to_array_and_gets_next_once() {
	source := 'var gets = 0; class TestIterator extends Iterator { get next() { gets++; var n = 3; return function() { return n > 0 ? { done: false, value: --n } : { done: true }; }; } } var iterator = new TestIterator(); iterator.toArray().join("-") + ":" + gets + ":" + (iterator instanceof Iterator);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2-1-0:1:true'
}

fn test_runtime_iterator_helper_for_of_keeps_active_slot() {
	source := 'var gets = 0; var calls = 0; class TestIterator extends Iterator { get next() { gets++; var n = 4; return function() { calls++; return n > 0 ? { done: false, value: --n } : { done: true }; }; } } var seen = 0; for (const value of new TestIterator().map(x => x)) { seen++; } seen + ":" + calls + ":" + gets;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '4:5:1'
}

fn test_runtime_iterator_prototype_to_array_supports_plain_iterators() {
	source := 'var count = 2; var plain = { next() { return count-- > 0 ? { done: false, value: count } : { done: true }; } }; var caught = ""; try { Iterator.prototype.toArray.call(null); } catch (e) { caught = e.name; } Iterator.prototype.toArray.call(plain).join("-") + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1-0:TypeError'
}

fn test_runtime_iterator_helpers_consume_remaining_values() {
	result := run('var it = Iterator.from(["a", "b", "c"]); var first = it.next().value; first + ":" + it.map((x, index) => x + index).toArray().join("-") + ":" + it.next().done;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a:b0-c1:true'
}

fn test_runtime_iterator_drop_flat_map_and_reduce_helpers() {
	result := run('Iterator.from([1, 2, 3]).drop(1).flatMap(x => [x, x * 10]).reduce((sum, value) => sum + value, 0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '55'
}

fn test_runtime_iterator_flat_map_is_lazy_across_inner_iterator() {
	source := 'var calls = 0; var iter = Iterator.from([1, 2]).flatMap(x => { calls++; return [x, x + 10]; }); var a = iter.next().value; var b = iter.next().value; calls + ":" + a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:11'
}

fn test_runtime_iterator_flat_map_rejects_reentrant_next() {
	source := 'var enter = 0; var iter; class TestIterator extends Iterator { next() { enter++; iter.next(); return { done: false, value: [1] }; } } iter = new TestIterator().flatMap(x => x); var caught = ""; try { iter.next(); } catch (e) { caught = e.name; } caught + ":" + enter;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'TypeError:1'
}

fn test_runtime_iterator_flat_map_accepts_boxed_primitive_iterables() {
	source := 'Number.prototype[Symbol.iterator] = function* () { let i = 0; let target = this >>> 0; while (i < target) { yield i; ++i; } }; Iterator.from([0]).flatMap(() => new Number(3)).toArray().join("-") + ":" + Array.from(3).join("-");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0-1-2:0-1-2'
}

fn test_runtime_iterator_predicate_helpers() {
	result := run('Iterator.from([1, 2, 3]).some(x => x === 2) + ":" + Iterator.from([2, 4]).every(x => x % 2 === 0) + ":" + Iterator.from(["a", "bb", "c"]).find(x => x.length === 2);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:bb'
}

fn test_runtime_iterator_terminal_predicates_support_plain_iterators_and_close() {
	source := 'var count = 0; var plain = { next() { return count < 3 ? { done: false, value: count++ } : { done: true }; } }; var some = Iterator.prototype.some.call(plain, v => v === 1); var rest = plain.next().value; var closed = 0; class TestIterator extends Iterator { next() { return { done: false, value: 1 }; } return() { closed++; return {}; } } var caught = ""; try { new TestIterator().find(() => { throw new Error("boom"); }); } catch (e) { caught = e.name; } some + ":" + rest + ":" + caught + ":" + closed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:2:Error:1'
}

fn test_runtime_iterator_for_each_helper() {
	result := run('var out = ""; Iterator.from(["a", "b"]).forEach((value, index) => { out += value + index; }); out;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a0b1'
}

fn test_runtime_iterator_reduce_for_each_support_plain_iterators_and_close() {
	source := 'var count = 0; var plain = { next() { return count < 3 ? { done: false, value: ++count } : { done: true }; } }; var sum = Iterator.prototype.reduce.call(plain, (memo, value, index) => memo + value + index, 0); var n = 0; var out = ""; Iterator.prototype.forEach.call({ next() { return n < 2 ? { done: false, value: n++ } : { done: true }; } }, (value, index) => { out += value + ":" + index + "|"; }); var closed = 0; class TestIterator extends Iterator { next() { return { done: false, value: 1 }; } return() { closed++; return {}; } } var caught = ""; try { new TestIterator().forEach(() => { throw new Error("boom"); }); } catch (e) { caught = e.name; } sum + ":" + out + ":" + caught + ":" + closed;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '9:0:0|1:1|:Error:1'
}
