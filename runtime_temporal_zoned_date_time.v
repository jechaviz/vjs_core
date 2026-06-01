module veloscript_core

import math

const temporal_zoned_date_time_native_name = 'Global.Temporal.ZonedDateTime'
const temporal_zoned_date_time_name = 'Temporal.ZonedDateTime'

fn builtin_temporal_zoned_date_time_constructor() Value {
	prototype := builtin_temporal_zoned_date_time_prototype_object()
	mut hidden := function_with_metadata(native_function_value(temporal_zoned_date_time_native_name, 0),
		'ZonedDateTime', 2).hidden.clone()
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return native_function_value(temporal_zoned_date_time_native_name, 0).with_hidden_static_methods(hidden)
}

fn builtin_temporal_zoned_date_time_prototype_object() Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': global_native_function('Temporal.ZonedDateTime')
		tag_key:       string_value(temporal_zoned_date_time_name)
	}
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_prototype_identity({}, hidden, builtin_object_prototype_object(),
		'Temporal.ZonedDateTime.prototype', 'Temporal.ZonedDateTime.prototype')
}

fn (mut runtime Runtime) temporal_zoned_date_time_construct_values(values []Value) !Value {
	epoch_nanoseconds := if values.len > 0 { values[0] } else { undefined_value() }
	if epoch_nanoseconds.kind != .bigint {
		return runtime.throw_type_error('Temporal.ZonedDateTime epochNanoseconds must be a BigInt')
	}
	time_zone := if values.len > 1 { values[1] } else { undefined_value() }
	if time_zone.kind == .undefined || time_zone.kind == .null {
		return runtime.throw_type_error('Temporal.ZonedDateTime timeZone is required')
	}
	calendar := if values.len > 2 { values[2] } else { string_value('iso8601') }
	return runtime.temporal_zoned_date_time_object(epoch_nanoseconds, time_zone, calendar,
		runtime.current_temporal_zoned_date_time_prototype())
}

fn (mut runtime Runtime) temporal_zoned_date_time_construct_values_with_new_target(values []Value, target Value, new_target Value) !Value {
	result := runtime.temporal_zoned_date_time_construct_values(values)!
	if runtime.throwing {
		return result
	}
	return runtime.reflect_apply_new_target(result, target, new_target)!
}

fn (mut runtime Runtime) temporal_zoned_date_time_object(epoch_nanoseconds Value, time_zone Value, calendar Value, prototype Value) Value {
	hidden := {
		'epochNanoseconds': epoch_nanoseconds
		'timeZone':         time_zone
		'calendar':         calendar
	}
	return runtime.object_value_with_identity(object_value_with_prototype({}, hidden, prototype,
		temporal_zoned_date_time_name))
}

fn (mut runtime Runtime) current_temporal_zoned_date_time_prototype() Value {
	temporal := runtime.lookup('Temporal') or {
		return builtin_temporal_zoned_date_time_prototype_object()
	}
	constructor := runtime.object_get_property_value(temporal, 'ZonedDateTime') or {
		return builtin_temporal_zoned_date_time_prototype_object()
	}
	prototype := runtime.object_get_property_value(constructor, 'prototype') or {
		return builtin_temporal_zoned_date_time_prototype_object()
	}
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return builtin_temporal_zoned_date_time_prototype_object()
}

fn temporal_zoned_date_time_plain_date_parts(value Value) ?TemporalPlainDateParts {
	epoch := temporal_zoned_date_time_epoch_nanoseconds(value) or { return none }
	unix_epoch := TemporalPlainDateParts{
		year:  1970
		month: 1
		day:   1
	}
	day_delta := int(math.floor(epoch / temporal_day_nanoseconds_f64))
	return temporal_plain_date_from_epoch_day(temporal_plain_date_epoch_day(unix_epoch) + day_delta)
}
