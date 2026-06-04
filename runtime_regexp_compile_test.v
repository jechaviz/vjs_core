module veloscript_core

fn test_runtime_regexp_compile_invalid_flags_are_catchable() {
	result := run('var r = /abcd/ig; var caught = false; try { r.compile("", "igi"); } catch (e) { caught = e.name === "SyntaxError"; } caught + ":" + r.toString() + ":" + r.test("AbCD");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:/abcd/gi:true'
}

fn test_runtime_regexp_compile_preserves_non_writable_last_index() {
	result := run('var r = /initial/; Object.defineProperty(r, "lastIndex", {value: 45, writable: false}); var caught = false; try { r.compile(/updated/gi); } catch (e) { caught = e.name === "TypeError"; } caught + ":" + r.toString() + ":" + r.lastIndex;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:/updated/gi:45'
}

fn test_runtime_regexp_compile_ignores_regexp_pattern_properties() {
	result := run('var r = /abc/g; var p = /def/i; var count = 0; Object.defineProperties(r, {flags: {get: function() { count += 1; }}}); Object.defineProperties(p, {flags: {get: function() { count += 1; }}}); r.compile(p); count + ":" + r.toString();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:/def/i'
}

fn test_runtime_regexp_compile_rejects_cross_realm_receivers() {
	result := run('var other = $262.createRealm().global; var r = new RegExp(""); var o = new other.RegExp(""); var a = false; var b = false; try { RegExp.prototype.compile.call(o); } catch (e) { a = e.name === "TypeError"; } try { other.RegExp.prototype.compile.call(r); } catch (e) { b = e.name === "TypeError"; } a + ":" + b + ":" + (o.compile() === o);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_regexp_compile_rejects_subclass_receivers() {
	result := run('var r = new (class extends RegExp {})(""); var a = false; var b = false; try { r.compile(); } catch (e) { a = e.name === "TypeError"; } try { RegExp.prototype.compile.call(r); } catch (e) { b = e.name === "TypeError"; } a + ":" + b;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true'
}

fn test_runtime_regexp_subclass_instances_keep_regexp_prototype_chain() {
	source := 'class R extends RegExp { marker() { return "m"; } } var r = new R("a"); ' +
		'typeof r.compile + ":" + typeof r.marker +
		":" +
		(r instanceof R) +
		":" +
		(r instanceof RegExp);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:function:true:true'
}
