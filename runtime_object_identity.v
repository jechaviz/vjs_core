module veloscript_core

const object_identity_key = '__veloscript_object_id'

fn (mut runtime Runtime) object_value_with_identity(value Value) Value {
	if value.kind != .object {
		return value
	}
	if _ := value.hidden[object_identity_key] {
		return value
	}
	id := 'object:${runtime.object_next_id}'
	runtime.object_next_id++
	mut hidden := value.hidden.clone()
	hidden[object_identity_key] = string_value(id)
	return value_with_own_properties(value, value.fields, hidden)
}

fn (mut runtime Runtime) object_constructor_value(value Value) Value {
	result := match value.kind {
		.boolean { runtime.boolean_object_constructor_values([value]) }
		.number { runtime.number_object_constructor_values([value]) }
		.str { runtime.string_object_constructor_values([value]) }
		.bigint {
			object_value_with_prototype({
				'value': value
			}, {}, runtime.current_constructor_prototype('BigInt', builtin_bigint_prototype_object()),
				'BigInt')
		}
		.symbol {
			object_value_with_prototype({
				'value': value
			}, {}, runtime.current_constructor_prototype('Symbol', builtin_symbol_prototype_object()),
				'Symbol')
		}
		else { object_constructor_value(value) }
	}
	if result.kind == .object {
		return runtime.object_value_with_identity(result)
	}
	return result
}

fn object_identity(value Value) ?string {
	marker := value.hidden[object_identity_key] or { return none }
	if marker.kind != .str {
		return none
	}
	return marker.text
}

fn same_object_identity(left Value, right Value) bool {
	left_id := object_identity(left) or { return false }
	right_id := object_identity(right) or { return false }
	return left_id == right_id
}

fn builtin_object_with_identity(fields map[string]Value, hidden map[string]Value, text string, id string) Value {
	mut tagged := hidden.clone()
	tagged[object_identity_key] = string_value('object:${id}')
	return object_value_with_hidden(fields, tagged, text)
}

fn builtin_object_with_prototype_identity(fields map[string]Value, hidden map[string]Value, prototype Value, text string, id string) Value {
	mut tagged := object_value_with_prototype(fields, hidden, prototype, text)
	mut tagged_hidden := tagged.hidden.clone()
	tagged_hidden[object_identity_key] = string_value('object:${id}')
	return value_with_own_properties(tagged, tagged.fields, tagged_hidden)
}
