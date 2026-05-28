module veloscript_core

fn regexp_last_index_value(base Value) Value {
	if 'lastIndex' in base.fields {
		return base.fields['lastIndex']
	}
	if 'lastIndex' in base.hidden {
		return base.hidden['lastIndex']
	}
	if base.number != base.number || base.number < 0 {
		return number_value(0)
	}
	return number_value(base.number)
}

fn regexp_reinitialized_value(base Value, compiled Value) Value {
	return Value{
		kind:         .regexp
		text:         compiled.text
		number:       base.number
		fields:       base.fields.clone()
		hidden:       base.hidden.clone()
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
		flags:        compiled.flags
	}
}

fn regexp_with_last_index(base Value, last_index int) Value {
	mut fields := base.fields.clone()
	mut hidden := base.hidden.clone()
	value := number_value(last_index)
	if _ := fields['lastIndex'] {
		fields['lastIndex'] = value
	} else if _ := hidden['lastIndex'] {
		hidden['lastIndex'] = value
	}
	return Value{
		kind:         .regexp
		text:         base.text
		number:       last_index
		fields:       fields
		hidden:       hidden
		has_proto:    base.has_proto
		proto_fields: base.proto_fields.clone()
		proto_hidden: base.proto_hidden.clone()
		extensible:   base.extensible
		sealed:       base.sealed
		frozen:       base.frozen
		flags:        base.flags
	}
}

fn (mut runtime Runtime) regexp_reset_last_index_or_throw(base Value) Value {
	if !object_allows_property_write(base, 'lastIndex') {
		return runtime.throw_type_error('RegExp lastIndex is not writable')
	}
	return regexp_with_last_index(base, 0)
}

fn regexp_property_descriptor(base Value, key string) OwnProperty {
	getter := base.hidden[accessor_get_key(key)] or { undefined_value() }
	setter := base.hidden[accessor_set_key(key)] or { undefined_value() }
	if getter.kind != .undefined || setter.kind != .undefined {
		return OwnProperty{
			exists:       true
			get:          getter
			set:          setter
			configurable: true
			accessor:     true
		}
	}
	if key in base.fields {
		return OwnProperty{
			exists:       true
			value:        base.fields[key]
			writable:     property_descriptor_writable(base, key)
			enumerable:   true
			configurable: true
		}
	}
	if key in base.hidden {
		return OwnProperty{
			exists:       true
			value:        base.hidden[key]
			writable:     property_descriptor_writable(base, key)
			configurable: true
		}
	}
	if key == 'lastIndex' {
		return OwnProperty{
			exists:       true
			value:        regexp_last_index_value(base)
			writable:     property_descriptor_writable(base, key)
			configurable: false
		}
	}
	return OwnProperty{}
}
