module veloscript_core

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
