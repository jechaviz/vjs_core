module veloscript_core

fn test_runtime_map_iterator_prototype_tag_and_next_receiver() {
	source := 'var proto = Object.getPrototypeOf(new Map()[Symbol.iterator]()); var tag = Object.getOwnPropertyDescriptor(proto, Symbol.toStringTag); var caught = ""; try { new Map().keys().next.call(false); } catch (e) { caught = e.name + ":" + (e.constructor === TypeError); } var other = new Map().keys().next.call(new Map()[Symbol.iterator]()); tag.value + ":" + tag.writable + ":" + tag.enumerable + ":" + tag.configurable + ":" + caught + ":" + other.done;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'Map Iterator:false:false:true:TypeError:true:true'
}
