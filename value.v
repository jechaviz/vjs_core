module veloscript_core

pub enum ValueKind {
	undefined
	null
	boolean
	number
	bigint
	str
	symbol
	regexp
	date
	object
	array
	set
	map
	promise
	proxy
	func
	native_func
	dom_node
	class_list
}

pub struct Value {
pub mut:
	kind           ValueKind
	text           string
	number         f64
	boolean        bool
	fields         map[string]Value
	hidden         map[string]Value
	has_proto      bool
	proto_fields   map[string]Value
	proto_hidden   map[string]Value
	extensible     bool = true
	sealed         bool
	frozen         bool
	items          []Value
	closure        map[string]Value
	params         []string
	defaults       []Expr
	rest           string
	body           []Stmt
	methods        map[string]Value
	selector       string
	flags          string
	uses_arguments bool
	has_func_decls bool
	body_strict    bool
	has_defaults   bool
}

pub fn undefined_value() Value {
	return Value{
		kind: .undefined
	}
}

pub fn null_value() Value {
	return Value{
		kind: .null
	}
}

pub fn bool_value(value bool) Value {
	return Value{
		kind:    .boolean
		boolean: value
	}
}

pub fn number_value(value f64) Value {
	return Value{
		kind:   .number
		number: value
	}
}

pub fn bigint_value(value string) Value {
	return Value{
		kind: .bigint
		text: value
	}
}

pub fn string_value(value string) Value {
	return Value{
		kind: .str
		text: value
	}
}

pub fn symbol_value(value string) Value {
	return Value{
		kind: .symbol
		text: value
	}
}

pub fn regexp_value(pattern string, flags string) Value {
	return Value{
		kind:  .regexp
		text:  pattern
		flags: flags
	}
}

pub fn date_value(ms f64) Value {
	return Value{
		kind:   .date
		number: ms
		text:   trim_number(ms)
	}
}

pub fn object_value(fields map[string]Value) Value {
	return object_value_with_text(fields, '')
}

pub fn object_value_with_text(fields map[string]Value, text string) Value {
	return object_value_with_hidden(fields, {}, text)
}

pub fn object_value_with_hidden(fields map[string]Value, hidden map[string]Value, text string) Value {
	return Value{
		kind:   .object
		text:   text
		fields: fields.clone()
		hidden: hidden.clone()
	}
}

pub fn object_value_with_prototype(fields map[string]Value, hidden map[string]Value, prototype Value, text string) Value {
	mut own_hidden := hidden.clone()
	if is_object_like_prototype(prototype) {
		own_hidden[object_prototype_storage_key] = prototype
	}
	return Value{
		kind:         .object
		text:         text
		fields:       fields.clone()
		hidden:       own_hidden
		has_proto:    is_object_like_prototype(prototype)
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
	}
}

pub fn object_value_with_shallow_prototype(fields map[string]Value, hidden map[string]Value, prototype Value, text string) Value {
	mut own_hidden := hidden.clone()
	if is_object_like_prototype(prototype) {
		own_hidden[object_prototype_storage_key] = prototype
	}
	return Value{
		kind:      .object
		text:      text
		fields:    fields.clone()
		hidden:    own_hidden
		has_proto: is_object_like_prototype(prototype)
	}
}

pub fn array_value(items []Value) Value {
	prototype := builtin_array_prototype_object()
	return Value{
		kind:         .array
		has_proto:    true
		hidden:       {
			object_prototype_storage_key: prototype
		}
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        items.clone()
	}
}

pub fn arguments_value(items []Value) Value {
	return Value{
		kind:   .array
		text:   'Arguments'
		hidden: {
			'length': number_value(items.len)
		}
		items:  items.clone()
	}
}

fn array_value_owned(items []Value) Value {
	prototype := builtin_array_prototype_object()
	return Value{
		kind:         .array
		has_proto:    true
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        items
	}
}

pub fn array_value_with_fields(items []Value, fields map[string]Value) Value {
	return Value{
		kind:   .array
		fields: fields.clone()
		items:  items.clone()
	}
}

pub fn array_value_preserve_metadata(base Value, items []Value) Value {
	return Value{
		kind:         .array
		text:         base.text
		fields:       base.fields.clone()
		hidden:       base.hidden.clone()
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
		items:        items.clone()
		flags:        base.flags
	}
}

fn array_value_preserve_metadata_owned(base Value, items []Value) Value {
	return Value{
		kind:         .array
		text:         base.text
		fields:       base.fields.clone()
		hidden:       base.hidden.clone()
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
		items:        items
		flags:        base.flags
	}
}

pub fn set_value(items []Value) Value {
	prototype := builtin_set_prototype_object()
	return Value{
		kind:         .set
		has_proto:    true
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        items.clone()
	}
}

pub fn weak_set_value(items []Value) Value {
	return Value{
		kind:  .set
		text:  'WeakSet'
		items: items.clone()
	}
}

pub fn map_value(entries []Value) Value {
	prototype := builtin_map_prototype_object()
	return Value{
		kind:         .map
		has_proto:    true
		proto_fields: inherited_fields(prototype)
		proto_hidden: inherited_hidden(prototype)
		items:        entries.clone()
	}
}

pub fn weak_map_value(entries []Value) Value {
	return Value{
		kind:  .map
		text:  'WeakMap'
		items: entries.clone()
	}
}

pub fn promise_value(slot int) Value {
	return Value{
		kind:   .promise
		number: slot
		text:   slot.str()
	}
}

pub fn proxy_value(target Value, handler Value) Value {
	return Value{
		kind:   .proxy
		hidden: {
			proxy_target_key:  target
			proxy_handler_key: handler
		}
	}
}

pub fn function_value(params []string, body []Stmt) Value {
	return function_value_with_closure(params, [], '', body, {})
}

pub fn function_value_with_closure(params []string, defaults []Expr, rest string, body []Stmt, closure map[string]Value) Value {
	return Value{
		kind:           .func
		hidden:         {
			'prototype': object_value({})
			'length':    number_value(function_parameter_length(params, defaults))
		}
		params:         params.clone()
		defaults:       defaults.clone()
		rest:           rest
		body:           body.clone()
		closure:        closure.clone()
		uses_arguments: function_uses_arguments(defaults, body)
		has_func_decls: body_contains_function_declaration(body)
		body_strict:    has_strict_directive(body)
		has_defaults:   function_has_default_params(defaults)
	}
}

fn function_parameter_length(params []string, defaults []Expr) int {
	for index, _ in params {
		if index < defaults.len && defaults[index].kind != .empty {
			return index
		}
	}
	return params.len
}

pub fn function_value_with_methods(base Value, methods map[string]Value) Value {
	return Value{
		kind:           base.kind
		text:           base.text
		fields:         base.fields.clone()
		hidden:         base.hidden.clone()
		params:         base.params.clone()
		defaults:       base.defaults.clone()
		rest:           base.rest
		body:           base.body.clone()
		closure:        base.closure
		methods:        methods.clone()
		flags:          base.flags
		uses_arguments: base.uses_arguments
		has_func_decls: base.has_func_decls
		body_strict:    base.body_strict
		has_defaults:   base.has_defaults
	}
}

pub fn function_value_with_name(base Value, name string) Value {
	return Value{
		...base
		text: name
	}
}

pub fn function_value_with_flags(base Value, flags string) Value {
	return Value{
		kind:           base.kind
		text:           base.text
		fields:         base.fields.clone()
		hidden:         base.hidden.clone()
		params:         base.params.clone()
		defaults:       base.defaults.clone()
		rest:           base.rest
		body:           base.body.clone()
		closure:        base.closure
		methods:        base.methods.clone()
		flags:          flags
		uses_arguments: base.uses_arguments
		has_func_decls: base.has_func_decls
		body_strict:    base.body_strict
		has_defaults:   base.has_defaults
	}
}

pub fn function_value_with_body_strict(base Value, strict bool) Value {
	return Value{
		kind:           base.kind
		text:           base.text
		fields:         base.fields.clone()
		hidden:         base.hidden.clone()
		params:         base.params.clone()
		defaults:       base.defaults.clone()
		rest:           base.rest
		body:           base.body.clone()
		closure:        base.closure
		methods:        base.methods.clone()
		flags:          base.flags
		uses_arguments: base.uses_arguments
		has_func_decls: base.has_func_decls
		body_strict:    base.body_strict || strict
		has_defaults:   base.has_defaults
	}
}

pub fn value_with_fields(base Value, fields map[string]Value) Value {
	mut merged := base.fields.clone()
	for name, value in fields {
		merged[name] = value
	}
	return value_with_own_properties(base, merged, base.hidden)
}

pub fn value_with_own_properties(base Value, fields map[string]Value, hidden map[string]Value) Value {
	return Value{
		kind:           base.kind
		text:           base.text
		number:         base.number
		boolean:        base.boolean
		fields:         fields.clone()
		hidden:         hidden.clone()
		has_proto:      base.has_proto
		proto_fields:   base.proto_fields.clone()
		proto_hidden:   base.proto_hidden.clone()
		extensible:     base.extensible
		sealed:         base.sealed
		frozen:         base.frozen
		items:          base.items.clone()
		closure:        base.closure.clone()
		params:         base.params.clone()
		defaults:       base.defaults.clone()
		rest:           base.rest
		body:           base.body.clone()
		methods:        base.methods.clone()
		selector:       base.selector
		flags:          base.flags
		uses_arguments: base.uses_arguments
		has_func_decls: base.has_func_decls
		body_strict:    base.body_strict
		has_defaults:   base.has_defaults
	}
}

pub fn value_with_own_fields_shared_hidden(base Value, fields map[string]Value) Value {
	return Value{
		kind:           base.kind
		text:           base.text
		number:         base.number
		boolean:        base.boolean
		fields:         fields
		hidden:         base.hidden
		has_proto:      base.has_proto
		proto_fields:   base.proto_fields
		proto_hidden:   base.proto_hidden
		extensible:     base.extensible
		sealed:         base.sealed
		frozen:         base.frozen
		items:          base.items
		closure:        base.closure
		params:         base.params
		defaults:       base.defaults
		rest:           base.rest
		body:           base.body
		methods:        base.methods
		selector:       base.selector
		flags:          base.flags
		uses_arguments: base.uses_arguments
		has_func_decls: base.has_func_decls
		body_strict:    base.body_strict
		has_defaults:   base.has_defaults
	}
}

pub fn value_with_own_properties_owned(base Value, fields map[string]Value, hidden map[string]Value) Value {
	return Value{
		kind:           base.kind
		text:           base.text
		number:         base.number
		boolean:        base.boolean
		fields:         fields
		hidden:         hidden
		has_proto:      base.has_proto
		proto_fields:   base.proto_fields
		proto_hidden:   base.proto_hidden
		extensible:     base.extensible
		sealed:         base.sealed
		frozen:         base.frozen
		items:          base.items
		closure:        base.closure
		params:         base.params
		defaults:       base.defaults
		rest:           base.rest
		body:           base.body
		methods:        base.methods
		selector:       base.selector
		flags:          base.flags
		uses_arguments: base.uses_arguments
		has_func_decls: base.has_func_decls
		body_strict:    base.body_strict
		has_defaults:   base.has_defaults
	}
}

fn function_has_default_params(defaults []Expr) bool {
	for default_value in defaults {
		if default_value.kind != .empty {
			return true
		}
	}
	return false
}

pub fn native_function_value(name string, slot int) Value {
	return Value{
		kind:   .native_func
		text:   name
		number: slot
	}
}

pub fn dom_node_value(selector string) Value {
	return Value{
		kind:     .dom_node
		selector: selector
	}
}

pub fn class_list_value(selector string) Value {
	return Value{
		kind:     .class_list
		selector: selector
	}
}

pub fn (value Value) truthy() bool {
	if has_is_html_dda_slot(value) {
		return false
	}
	return match value.kind {
		.undefined { false }
		.null { false }
		.boolean { value.boolean }
		.number { value.number != 0 && value.number == value.number }
		.bigint { value.text != '0' }
		.str { value.text != '' }
		else { true }
	}
}

pub fn has_is_html_dda_slot(value Value) bool {
	return value.kind == .native_func && value.text == 'Test262.IsHTMLDDA'
}

pub fn (value Value) is_nullish() bool {
	return value.kind == .undefined || value.kind == .null
}
