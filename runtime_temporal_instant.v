module veloscript_core

const temporal_instant_native_name = 'Global.Temporal.Instant'
const temporal_instant_name = 'Temporal.Instant'
const temporal_instant_slot_epoch_nanoseconds = '[[Temporal.Instant.epochNanoseconds]]'
const temporal_instant_limit_nanoseconds_text = '8640000000000000000000'

fn builtin_temporal_instant_constructor() Value {
	prototype := builtin_temporal_instant_prototype_reference()
	mut hidden := function_with_metadata(native_function_value(temporal_instant_native_name, 0),
		'Instant', 1).hidden.clone()
	hidden['compare'] = static_native_function(temporal_instant_name, 'compare')
	hidden['from'] = static_native_function(temporal_instant_name, 'from')
	hidden['fromEpochMilliseconds'] = static_native_function(temporal_instant_name,
		'fromEpochMilliseconds')
	hidden['fromEpochNanoseconds'] = static_native_function(temporal_instant_name,
		'fromEpochNanoseconds')
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return native_function_value(temporal_instant_native_name, 0).with_hidden_static_methods(hidden)
}

fn builtin_temporal_instant_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, temporal_instant_prototype_hidden(),
		builtin_object_prototype_object(), 'Temporal.Instant.prototype',
		'Temporal.Instant.prototype')
}

fn builtin_temporal_instant_prototype_reference() Value {
	return builtin_object_with_prototype_identity({}, temporal_instant_prototype_hidden(),
		builtin_object_prototype_reference(), 'Temporal.Instant.prototype',
		'Temporal.Instant.prototype')
}

fn temporal_instant_prototype_hidden() map[string]Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': global_native_function('Temporal.Instant')
		tag_key:       string_value(temporal_instant_name)
	}
	hidden['add'] = temporal_instant_prototype_method('add', 1)
	hidden['equals'] = temporal_instant_prototype_method('equals', 1)
	hidden['round'] = temporal_instant_prototype_method('round', 1)
	hidden['since'] = temporal_instant_prototype_method('since', 1)
	hidden['subtract'] = temporal_instant_prototype_method('subtract', 1)
	hidden['toJSON'] = temporal_instant_prototype_method('toJSON', 0)
	hidden['toLocaleString'] = temporal_instant_prototype_method('toLocaleString', 0)
	hidden['toString'] = temporal_instant_prototype_method('toString', 0)
	hidden['toZonedDateTimeISO'] = temporal_instant_prototype_method('toZonedDateTimeISO', 1)
	hidden['valueOf'] = temporal_instant_prototype_method('valueOf', 0)
	hidden['until'] = temporal_instant_prototype_method('until', 1)
	hidden[accessor_get_key('epochMilliseconds')] =
		temporal_instant_prototype_getter('epochMilliseconds')
	hidden[accessor_get_key('epochNanoseconds')] =
		temporal_instant_prototype_getter('epochNanoseconds')
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn temporal_instant_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('${temporal_instant_name}.prototype.get.${name}',
		0), 'get ${name}', 0)
}

fn temporal_instant_prototype_method(name string, length int) Value {
	return function_with_metadata(native_function_value('${temporal_instant_name}.prototype.${name}',
		0), name, length)
}

fn is_temporal_instant_prototype_native(name string) bool {
	return name.starts_with('${temporal_instant_name}.prototype.')
}

fn is_temporal_instant_static_native(name string) bool {
	return name.starts_with('${temporal_instant_name}.')
}

fn temporal_instant_static_length(method string) int {
	return match method {
		'compare' { 2 }
		'from' { 1 }
		'fromEpochMilliseconds' { 1 }
		'fromEpochNanoseconds' { 1 }
		else { 0 }
	}
}

fn (mut runtime Runtime) call_temporal_instant_static_values(name string, args []Value) !Value {
	return match name {
		'compare' { runtime.temporal_instant_compare_values(args)! }
		'from' { runtime.temporal_instant_from_values(args)! }
		'fromEpochMilliseconds' { runtime.temporal_instant_from_epoch_milliseconds_values(args)! }
		'fromEpochNanoseconds' { runtime.temporal_instant_from_epoch_nanoseconds_values(args)! }
		else { error('unsupported ${temporal_instant_name}.${name}') }
	}
}

fn (mut runtime Runtime) temporal_instant_construct_values(values []Value) !Value {
	raw := if values.len > 0 { values[0] } else { undefined_value() }
	epoch := runtime.to_bigint_value(raw)!
	if runtime.throwing {
		return undefined_value()
	}
	if !bigint_decimal_integer_abs_lte(epoch.text, temporal_instant_limit_nanoseconds_text) {
		runtime.throw_js_error('RangeError', 'Temporal.Instant epochNanoseconds out of range')
		return undefined_value()
	}
	return runtime.temporal_instant_object(epoch, runtime.current_temporal_instant_prototype())
}

fn (mut runtime Runtime) temporal_instant_object(epoch_nanoseconds Value, prototype Value) Value {
	return runtime.object_value_with_identity(object_value_with_prototype({}, {
		temporal_instant_slot_epoch_nanoseconds: epoch_nanoseconds
	}, prototype, temporal_instant_name))
}

fn (mut runtime Runtime) current_temporal_instant_prototype() Value {
	return runtime.current_temporal_named_prototype('Instant',
		builtin_temporal_instant_prototype_reference())
}

fn (mut runtime Runtime) call_temporal_instant_prototype_native_values(func Value, receiver Value, args []Value) !Value {
	epoch := temporal_instant_epoch_nanoseconds(receiver) or {
		return runtime.throw_type_error('${func.text} receiver is not a Temporal.Instant')
	}
	if func.text == '${temporal_instant_name}.prototype.equals' {
		other := if args.len > 0 { args[0] } else { undefined_value() }
		other_epoch := runtime.temporal_instant_epoch_nanoseconds_from_value(other)!
		if runtime.throwing {
			return undefined_value()
		}
		return bool_value(bigint_decimal_compare_text(epoch.text, other_epoch) == 0)
	}
	if func.text == '${temporal_instant_name}.prototype.add' {
		return runtime.temporal_instant_add_or_subtract_value(epoch, args, 'add')!
	}
	if func.text == '${temporal_instant_name}.prototype.subtract' {
		return runtime.temporal_instant_add_or_subtract_value(epoch, args, 'subtract')!
	}
	if func.text == '${temporal_instant_name}.prototype.round' {
		return runtime.temporal_instant_round_value(epoch, args)!
	}
	if func.text == '${temporal_instant_name}.prototype.since' {
		return runtime.temporal_instant_difference_value(epoch, args, 'since')!
	}
	if func.text == '${temporal_instant_name}.prototype.until' {
		return runtime.temporal_instant_difference_value(epoch, args, 'until')!
	}
	if func.text == '${temporal_instant_name}.prototype.toString' {
		return runtime.temporal_instant_to_string_value(epoch, args)!
	}
	if func.text == '${temporal_instant_name}.prototype.toJSON' {
		return string_value(temporal_instant_iso_string(epoch.text,
			temporal_instant_string_defaults()))
	}
	if func.text == '${temporal_instant_name}.prototype.toLocaleString' {
		return string_value(temporal_instant_iso_string(epoch.text,
			temporal_instant_string_defaults()))
	}
	if func.text == '${temporal_instant_name}.prototype.toZonedDateTimeISO' {
		return runtime.temporal_instant_to_zoned_date_time_iso_value(epoch, args)!
	}
	if func.text == '${temporal_instant_name}.prototype.valueOf' {
		return runtime.throw_type_error('Temporal.Instant cannot be converted to a primitive')
	}
	method := func.text.all_after('${temporal_instant_name}.prototype.get.')
	return match method {
		'epochNanoseconds' { epoch }
		'epochMilliseconds' { number_value(temporal_instant_epoch_milliseconds(epoch.text)) }
		else { error('unsupported ${func.text}') }
	}
}

fn temporal_instant_epoch_nanoseconds(value Value) ?Value {
	if value.kind != .object {
		return none
	}
	epoch := value.hidden[temporal_instant_slot_epoch_nanoseconds] or { return none }
	if epoch.kind != .bigint {
		return none
	}
	return epoch
}

fn temporal_instant_epoch_milliseconds(epoch_nanoseconds string) f64 {
	quotient, remainder := bigint_decimal_div_mod_text(epoch_nanoseconds, '1000000') or { return 0 }
	if epoch_nanoseconds.starts_with('-') && bigint_decimal_compare_text(remainder, '0') != 0 {
		return bigint_decimal_integer_to_f64(bigint_decimal_sub_text(quotient, '1'))
	}
	return bigint_decimal_integer_to_f64(quotient)
}
