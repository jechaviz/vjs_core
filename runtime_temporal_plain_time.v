module veloscript_core

const temporal_plain_time_native_name = 'Global.Temporal.PlainTime'
const temporal_plain_time_name = 'Temporal.PlainTime'
const temporal_plain_time_slot_hour = '[[Temporal.PlainTime.hour]]'
const temporal_plain_time_slot_minute = '[[Temporal.PlainTime.minute]]'
const temporal_plain_time_slot_second = '[[Temporal.PlainTime.second]]'
const temporal_plain_time_slot_millisecond = '[[Temporal.PlainTime.millisecond]]'
const temporal_plain_time_slot_microsecond = '[[Temporal.PlainTime.microsecond]]'
const temporal_plain_time_slot_nanosecond = '[[Temporal.PlainTime.nanosecond]]'

struct TemporalPlainTimeParts {
	hour        int
	minute      int
	second      int
	millisecond int
	microsecond int
	nanosecond  int
}

fn builtin_temporal_plain_time_constructor() Value {
	prototype := builtin_temporal_plain_time_prototype_reference()
	mut hidden := function_with_metadata(native_function_value(temporal_plain_time_native_name, 0),
		'PlainTime', 0).hidden.clone()
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	hidden['compare'] = static_native_function(temporal_plain_time_name, 'compare')
	hidden['from'] = static_native_function(temporal_plain_time_name, 'from')
	return native_function_value(temporal_plain_time_native_name, 0).with_hidden_static_methods(hidden)
}

fn builtin_temporal_plain_time_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, temporal_plain_time_prototype_hidden(),
		builtin_object_prototype_object(), 'Temporal.PlainTime.prototype',
		'Temporal.PlainTime.prototype')
}

fn builtin_temporal_plain_time_prototype_reference() Value {
	return builtin_object_with_prototype_identity({}, temporal_plain_time_prototype_hidden(),
		builtin_object_prototype_reference(), 'Temporal.PlainTime.prototype',
		'Temporal.PlainTime.prototype')
}

fn temporal_plain_time_prototype_hidden() map[string]Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': global_native_function('Temporal.PlainTime')
		tag_key:       string_value(temporal_plain_time_name)
	}
	temporal_plain_time_add_prototype_methods(mut hidden)
	temporal_plain_time_add_prototype_getters(mut hidden)
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn temporal_plain_time_add_prototype_methods(mut hidden map[string]Value) {
	for name in ['add', 'equals', 'round', 'since', 'subtract', 'toJSON', 'toLocaleString',
		'toString', 'until', 'valueOf', 'with'] {
		hidden[name] = temporal_plain_time_prototype_method(name,
			temporal_plain_time_prototype_method_length(name))
	}
}

fn temporal_plain_time_prototype_method(name string, length int) Value {
	return function_with_metadata(native_function_value('${temporal_plain_time_name}.prototype.${name}',
		0), name, length)
}

fn temporal_plain_time_prototype_method_length(name string) int {
	return match name {
		'add', 'equals', 'round', 'since', 'subtract', 'until', 'with' { 1 }
		else { 0 }
	}
}

fn temporal_plain_time_add_prototype_getters(mut hidden map[string]Value) {
	hidden[accessor_get_key('hour')] = temporal_plain_time_prototype_getter('hour')
	hidden[accessor_get_key('minute')] = temporal_plain_time_prototype_getter('minute')
	hidden[accessor_get_key('second')] = temporal_plain_time_prototype_getter('second')
	hidden[accessor_get_key('millisecond')] = temporal_plain_time_prototype_getter('millisecond')
	hidden[accessor_get_key('microsecond')] = temporal_plain_time_prototype_getter('microsecond')
	hidden[accessor_get_key('nanosecond')] = temporal_plain_time_prototype_getter('nanosecond')
}

fn temporal_plain_time_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('${temporal_plain_time_name}.prototype.get.${name}',
		0), 'get ${name}', 0)
}

fn is_temporal_plain_time_prototype_native(name string) bool {
	return name.starts_with('${temporal_plain_time_name}.prototype.')
}

fn is_temporal_plain_time_static_native(name string) bool {
	return name.starts_with('${temporal_plain_time_name}.')
}

fn temporal_plain_time_static_length(method string) int {
	return match method {
		'compare' { 2 }
		'from' { 1 }
		else { 0 }
	}
}

fn (mut runtime Runtime) call_temporal_plain_time_static_values(name string, args []Value) !Value {
	return match name {
		'compare' { runtime.temporal_plain_time_compare_values(args)! }
		'from' { runtime.temporal_plain_time_from_values(args)! }
		else { error('unsupported ${temporal_plain_time_name}.${name}') }
	}
}

fn (mut runtime Runtime) temporal_plain_time_construct_values(values []Value) !Value {
	parts := TemporalPlainTimeParts{
		hour:        runtime.temporal_plain_time_part(values, 0, 'hour')!
		minute:      runtime.temporal_plain_time_part(values, 1, 'minute')!
		second:      runtime.temporal_plain_time_part(values, 2, 'second')!
		millisecond: runtime.temporal_plain_time_part(values, 3, 'millisecond')!
		microsecond: runtime.temporal_plain_time_part(values, 4, 'microsecond')!
		nanosecond:  runtime.temporal_plain_time_part(values, 5, 'nanosecond')!
	}
	if runtime.throwing {
		return undefined_value()
	}
	if !temporal_plain_time_parts_valid(parts) {
		runtime.throw_js_error('RangeError', 'Temporal.PlainTime fields out of range')
		return undefined_value()
	}
	return runtime.temporal_plain_time_object(parts,
		runtime.current_temporal_plain_time_prototype())
}

fn (mut runtime Runtime) temporal_plain_time_part(values []Value, index int, name string) !int {
	if index >= values.len || values[index].kind == .undefined {
		return 0
	}
	number := runtime.to_number_value(values[index])!
	if runtime.throwing {
		return 0
	}
	if !is_finite_number(number) || !is_integer_number(number) {
		runtime.throw_js_error('RangeError', 'Temporal.PlainTime ${name} must be an integer')
		return 0
	}
	return int(number)
}

fn temporal_plain_time_parts_valid(parts TemporalPlainTimeParts) bool {
	return parts.hour >= 0 && parts.hour <= 23 && parts.minute >= 0 && parts.minute <= 59
		&& parts.second >= 0 && parts.second <= 59 && parts.millisecond >= 0
		&& parts.millisecond <= 999 && parts.microsecond >= 0 && parts.microsecond <= 999
		&& parts.nanosecond >= 0 && parts.nanosecond <= 999
}

fn (mut runtime Runtime) temporal_plain_time_object(parts TemporalPlainTimeParts, prototype Value) Value {
	return runtime.object_value_with_identity(object_value_with_prototype({}, {
		temporal_plain_time_slot_hour:        number_value(parts.hour)
		temporal_plain_time_slot_minute:      number_value(parts.minute)
		temporal_plain_time_slot_second:      number_value(parts.second)
		temporal_plain_time_slot_millisecond: number_value(parts.millisecond)
		temporal_plain_time_slot_microsecond: number_value(parts.microsecond)
		temporal_plain_time_slot_nanosecond:  number_value(parts.nanosecond)
	}, prototype, temporal_plain_time_name))
}

fn (mut runtime Runtime) current_temporal_plain_time_prototype() Value {
	return runtime.current_temporal_named_prototype('PlainTime',
		builtin_temporal_plain_time_prototype_reference())
}

fn (mut runtime Runtime) call_temporal_plain_time_prototype_native_values(func Value, receiver Value, args []Value) !Value {
	parts := temporal_plain_time_parts(receiver) or {
		return runtime.throw_type_error('${func.text} receiver is not a Temporal.PlainTime')
	}
	if func.text == '${temporal_plain_time_name}.prototype.equals' {
		other := if args.len > 0 { args[0] } else { undefined_value() }
		other_parts := runtime.to_temporal_plain_time_parts(other, TemporalPlainTimeFromOptions{})!
		if runtime.throwing {
			return undefined_value()
		}
		return bool_value(temporal_plain_time_day_nanoseconds(parts) == temporal_plain_time_day_nanoseconds(other_parts))
	}
	if func.text == '${temporal_plain_time_name}.prototype.add' {
		return runtime.temporal_plain_time_add_or_subtract_value(parts, args, 'add')!
	}
	if func.text == '${temporal_plain_time_name}.prototype.subtract' {
		return runtime.temporal_plain_time_add_or_subtract_value(parts, args, 'subtract')!
	}
	if func.text == '${temporal_plain_time_name}.prototype.round' {
		return runtime.temporal_plain_time_round_value(parts, args)!
	}
	if func.text == '${temporal_plain_time_name}.prototype.since' {
		return runtime.temporal_plain_time_difference_value(parts, args, 'since')!
	}
	if func.text == '${temporal_plain_time_name}.prototype.until' {
		return runtime.temporal_plain_time_difference_value(parts, args, 'until')!
	}
	if func.text == '${temporal_plain_time_name}.prototype.toString' {
		runtime.temporal_plain_time_to_string_options_guard(args)!
		if runtime.throwing {
			return undefined_value()
		}
		return string_value(temporal_plain_time_iso_string(parts))
	}
	if func.text == '${temporal_plain_time_name}.prototype.toJSON'
		|| func.text == '${temporal_plain_time_name}.prototype.toLocaleString' {
		return string_value(temporal_plain_time_iso_string(parts))
	}
	if func.text == '${temporal_plain_time_name}.prototype.valueOf' {
		return runtime.throw_type_error('Temporal.PlainTime cannot be converted to a primitive')
	}
	if func.text == '${temporal_plain_time_name}.prototype.with' {
		return runtime.temporal_plain_time_with_value(parts, args)!
	}
	method := func.text.all_after('${temporal_plain_time_name}.prototype.get.')
	return match method {
		'hour' { number_value(parts.hour) }
		'minute' { number_value(parts.minute) }
		'second' { number_value(parts.second) }
		'millisecond' { number_value(parts.millisecond) }
		'microsecond' { number_value(parts.microsecond) }
		'nanosecond' { number_value(parts.nanosecond) }
		else { error('unsupported ${func.text}') }
	}
}

fn temporal_plain_time_parts(value Value) ?TemporalPlainTimeParts {
	if value.kind != .object || value.text != temporal_plain_time_name {
		return none
	}
	return TemporalPlainTimeParts{
		hour:        int((value.hidden[temporal_plain_time_slot_hour] or { return none }).number)
		minute:      int((value.hidden[temporal_plain_time_slot_minute] or { return none }).number)
		second:      int((value.hidden[temporal_plain_time_slot_second] or { return none }).number)
		millisecond: int((value.hidden[temporal_plain_time_slot_millisecond] or { return none }).number)
		microsecond: int((value.hidden[temporal_plain_time_slot_microsecond] or { return none }).number)
		nanosecond:  int((value.hidden[temporal_plain_time_slot_nanosecond] or { return none }).number)
	}
}
