module veloscript_core

fn test_runtime_symbol_for_and_key_for_seed() {
	result := run('var a = Symbol.for("shared"); var b = Symbol.for("shared"); (a === b) + ":" + Symbol.keyFor(a) + ":" + typeof Symbol("local");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:shared:symbol'
}

fn test_runtime_symbol_description_to_string_and_value_of() {
	result := run('var local = Symbol("local"); var shared = Symbol.for("shared"); local.description + ":" + local.toString() + ":" + String(shared) + ":" + shared.description + ":" + (local.valueOf() === local) + ":" + Symbol.iterator.description;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'local:Symbol(local):Symbol(shared):shared:true:Symbol.iterator'
}

fn test_runtime_symbol_constructor_and_for_use_to_string() {
	source := 'var calls = []; var desc = { toString: function(){ calls.push("desc"); return "local:part"; } }; var key = { toString: function(){ calls.push("key"); return "shared:key"; } }; var local = Symbol(desc); var shared = Symbol.for(key); var implicit = Symbol.for(); var noDesc = Symbol(undefined); var emptyDesc = Symbol(""); var symbolDesc = ""; try { Symbol(Symbol("x")); } catch (e) { symbolDesc = e.name; } var symbolKey = ""; try { Symbol.for(Symbol("x")); } catch (e) { symbolKey = e.name; } [local.description, Symbol.keyFor(shared), Symbol.keyFor(implicit), calls.join(","), symbolDesc, symbolKey, noDesc.description, noDesc.toString(), emptyDesc.description, emptyDesc.toString()].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'local:part|shared:key|undefined|desc,key|TypeError|TypeError||Symbol()||Symbol()'
}
