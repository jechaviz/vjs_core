module veloscript_core

fn test_runtime_array_json_string_static_methods_are_readable() {
	result := run('typeof Array.from + ":" + typeof Array.isArray + ":" + typeof JSON.parse + ":" + typeof JSON.stringify + ":" + typeof String.fromCharCode;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:function:function:function'
}

fn test_runtime_array_json_string_static_methods_detached_calls() {
	result := run('var from = Array.from; var of = Array.of; var isArray = Array.isArray; var parse = JSON.parse; var stringify = JSON.stringify; var chars = String.fromCharCode; from("ab").join("-") + ":" + of(1, 2).join("-") + ":" + isArray([]) + ":" + parse("{\\"x\\":3}").x + ":" + stringify([1, true]) + ":" + chars(86, 83);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'a-b:1-2:true:3:[1,true]:VS'
}

fn test_runtime_array_json_string_static_methods_are_non_enumerable() {
	result := run('Object.keys(Array).length + ":" + Object.keys(JSON).length + ":" + Object.keys(String).length + ":" + Object.getOwnPropertyNames(Array).includes("from") + ":" + Object.getOwnPropertyNames(JSON).includes("parse") + ":" + Object.getOwnPropertyNames(String).includes("fromCharCode");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '0:0:0:true:true:true'
}

fn test_runtime_static_builtin_function_lengths_are_spec_metadata() {
	source := 'Array.isArray.length + ":" + Array.from.length + ":" + JSON.parse.length + ":" + JSON.stringify.length + ":" + Reflect.apply.length + ":" + Object.defineProperty.length + ":" + Math.max.length + ":" + Number.parseInt.length + ":" + Promise.withResolvers.length;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '1:1:2:3:3:3:2:2:0'
}

fn test_runtime_json_symbol_to_string_tag_descriptor() {
	source := 'var d = Object.getOwnPropertyDescriptor(JSON, Symbol.toStringTag); JSON[Symbol.toStringTag] + ":" + d.value + ":" + d.writable + ":" + d.enumerable + ":" + d.configurable + ":" + Object.getOwnPropertySymbols(JSON).includes(Symbol.toStringTag);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'JSON:JSON:false:false:true:true'
}
