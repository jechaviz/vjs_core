module veloscript_core

const primitive_wrapper_value_storage_key = '__veloscript_primitive_wrapper_value__'

fn primitive_wrapper_value_hidden(inner Value) map[string]Value {
	mut hidden := map[string]Value{}
	hidden[primitive_wrapper_value_storage_key] = inner
	return hidden
}

fn primitive_wrapper_inner_value(wrapper Value) Value {
	if inner := wrapper.hidden[primitive_wrapper_value_storage_key] {
		return inner
	}
	if inner := wrapper.fields['value'] {
		return inner
	}
	if inner := wrapper.hidden['value'] {
		return inner
	}
	return undefined_value()
}
