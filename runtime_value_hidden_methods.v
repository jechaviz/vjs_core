module veloscript_core

fn (value Value) with_hidden_static_methods(hidden map[string]Value) Value {
	return Value{
		kind:           value.kind
		text:           value.text
		number:         value.number
		boolean:        value.boolean
		fields:         value.fields.clone()
		hidden:         hidden.clone()
		has_proto:      value.has_proto
		proto_fields:   value.proto_fields.clone()
		proto_hidden:   value.proto_hidden.clone()
		extensible:     value.extensible
		sealed:         value.sealed
		frozen:         value.frozen
		items:          value.items.clone()
		params:         value.params.clone()
		defaults:       value.defaults.clone()
		rest:           value.rest
		body:           value.body.clone()
		closure:        value.closure.clone()
		methods:        value.methods.clone()
		selector:       value.selector
		flags:          value.flags
		uses_arguments: value.uses_arguments
		has_func_decls: value.has_func_decls
		body_strict:    value.body_strict
		has_defaults:   value.has_defaults
	}
}
