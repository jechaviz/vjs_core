module veloscript_core

import math

const temporal_zoned_date_time_native_name = 'Global.Temporal.ZonedDateTime'
const temporal_zoned_date_time_name = 'Temporal.ZonedDateTime'

fn builtin_temporal_zoned_date_time_constructor() Value {
	prototype := builtin_temporal_zoned_date_time_prototype_reference()
	mut hidden := function_with_metadata(native_function_value(temporal_zoned_date_time_native_name, 0),
		'ZonedDateTime', 2).hidden.clone()
	hidden['compare'] = static_native_function(temporal_zoned_date_time_name, 'compare')
	hidden['from'] = static_native_function(temporal_zoned_date_time_name, 'from')
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return native_function_value(temporal_zoned_date_time_native_name, 0).with_hidden_static_methods(hidden)
}

fn is_temporal_zoned_date_time_static_native(name string) bool {
	return name.starts_with('${temporal_zoned_date_time_name}.')
}

fn temporal_zoned_date_time_static_length(method string) int {
	return match method {
		'compare' { 2 }
		'from' { 1 }
		else { 0 }
	}
}

fn (mut runtime Runtime) call_temporal_zoned_date_time_static_values(name string, args []Value) !Value {
	return match name {
		'compare' { runtime.temporal_zoned_date_time_compare_values(args)! }
		'from' { runtime.temporal_zoned_date_time_from_values(args)! }
		else { error('unsupported ${temporal_zoned_date_time_name}.${name}') }
	}
}

fn builtin_temporal_zoned_date_time_prototype_object() Value {
	return builtin_object_with_prototype_identity({},
		temporal_zoned_date_time_prototype_hidden(true), builtin_object_prototype_object(),
		'Temporal.ZonedDateTime.prototype', 'Temporal.ZonedDateTime.prototype')
}

fn builtin_temporal_zoned_date_time_prototype_reference() Value {
	return builtin_object_with_prototype_identity({},
		temporal_zoned_date_time_prototype_hidden(false), builtin_object_prototype_reference(),
		'Temporal.ZonedDateTime.prototype', 'Temporal.ZonedDateTime.prototype')
}

fn temporal_zoned_date_time_prototype_hidden(include_methods bool) map[string]Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': global_native_function('Temporal.ZonedDateTime')
		tag_key:       string_value(temporal_zoned_date_time_name)
	}
	if include_methods {
		for name in temporal_zoned_date_time_prototype_method_names() {
			hidden[name] = temporal_zoned_date_time_prototype_method(name,
				temporal_zoned_date_time_prototype_method_length(name))
		}
		for field in temporal_zoned_date_time_accessor_names() {
			hidden[accessor_get_key(field)] = temporal_zoned_date_time_prototype_getter(field)
		}
		hidden[accessor_get_key('calendarId')] =
			temporal_zoned_date_time_prototype_getter('calendarId')
		hidden[accessor_get_key('timeZoneId')] =
			temporal_zoned_date_time_prototype_getter('timeZoneId')
	}
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn temporal_zoned_date_time_prototype_is_reference(value Value) bool {
	if value.kind != .object || value.text != 'Temporal.ZonedDateTime.prototype' {
		return false
	}
	identity := object_identity(value) or { return false }
	return identity == 'object:Temporal.ZonedDateTime.prototype'
}

fn temporal_zoned_date_time_prototype_reference_property_value(key string) Value {
	if key == 'constructor' {
		return global_native_function('Temporal.ZonedDateTime')
	}
	if key == property_key(symbol_to_string_tag_value()) {
		return string_value(temporal_zoned_date_time_name)
	}
	if temporal_zoned_date_time_prototype_method_name(key) {
		return temporal_zoned_date_time_prototype_method(key,
			temporal_zoned_date_time_prototype_method_length(key))
	}
	if is_accessor_storage_key(key) {
		field := accessor_visible_key(key)
		if temporal_zoned_date_time_accessor_name(field) {
			return temporal_zoned_date_time_prototype_getter(field)
		}
	}
	return undefined_value()
}

fn temporal_zoned_date_time_prototype_reference_has_property(key string) bool {
	return temporal_zoned_date_time_prototype_reference_property_value(key).kind != .undefined
		|| temporal_zoned_date_time_accessor_name(key)
}

fn temporal_zoned_date_time_prototype_method(name string, length int) Value {
	return function_with_metadata(native_function_value('${temporal_zoned_date_time_name}.prototype.${name}',
		0), name, length)
}

fn temporal_zoned_date_time_prototype_method_names() []string {
	return [
		'equals',
		'toJSON',
		'toLocaleString',
		'toInstant',
		'toPlainDate',
		'toPlainDateTime',
		'toPlainTime',
		'toString',
		'valueOf',
		'with',
		'withCalendar',
		'withTimeZone',
	]
}

fn temporal_zoned_date_time_prototype_method_name(name string) bool {
	return match name {
		'equals', 'toJSON', 'toLocaleString', 'toInstant', 'toPlainDate', 'toPlainDateTime',
		'toPlainTime', 'toString', 'valueOf', 'with', 'withCalendar', 'withTimeZone' {
			true
		}
		else {
			false
		}
	}
}

fn temporal_zoned_date_time_prototype_method_length(name string) int {
	return match name {
		'equals', 'with', 'withCalendar', 'withTimeZone' { 1 }
		else { 0 }
	}
}

fn temporal_zoned_date_time_accessor_names() []string {
	return ['epochMilliseconds', 'epochNanoseconds', 'year', 'month', 'monthCode', 'day', 'hour',
		'minute', 'second', 'millisecond', 'microsecond', 'nanosecond', 'offset', 'offsetNanoseconds',
		'dayOfWeek', 'dayOfYear', 'daysInWeek', 'daysInMonth', 'daysInYear', 'monthsInYear',
		'inLeapYear', 'weekOfYear', 'yearOfWeek', 'hoursInDay', 'era', 'eraYear']
}

fn temporal_zoned_date_time_accessor_name(name string) bool {
	return match name {
		'epochMilliseconds', 'epochNanoseconds', 'year', 'month', 'monthCode', 'day', 'hour',
		'minute', 'second', 'millisecond', 'microsecond', 'nanosecond', 'offset',
		'offsetNanoseconds', 'dayOfWeek', 'dayOfYear', 'daysInWeek', 'daysInMonth', 'daysInYear',
		'monthsInYear', 'inLeapYear', 'weekOfYear', 'yearOfWeek', 'hoursInDay', 'era', 'eraYear',
		'calendarId', 'timeZoneId' {
			true
		}
		else {
			false
		}
	}
}

fn temporal_zoned_date_time_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('${temporal_zoned_date_time_name}.prototype.get.${name}',
		0), 'get ${name}', 0)
}

fn is_temporal_zoned_date_time_prototype_native(name string) bool {
	return name.starts_with('${temporal_zoned_date_time_name}.prototype.')
}

fn (mut runtime Runtime) temporal_zoned_date_time_construct_values(values []Value) !Value {
	raw_epoch := if values.len > 0 { values[0] } else { undefined_value() }
	epoch_nanoseconds := runtime.to_bigint_value(raw_epoch)!
	if runtime.throwing {
		return undefined_value()
	}
	if !bigint_decimal_integer_abs_lte(epoch_nanoseconds.text,
		temporal_instant_limit_nanoseconds_text) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime epochNanoseconds out of range')
		return undefined_value()
	}
	raw_time_zone := if values.len > 1 { values[1] } else { undefined_value() }
	time_zone := runtime.temporal_zoned_date_time_constructor_time_zone(raw_time_zone)!
	if runtime.throwing {
		return undefined_value()
	}
	raw_calendar := if values.len > 2 { values[2] } else { undefined_value() }
	calendar := runtime.temporal_zoned_date_time_constructor_calendar(raw_calendar)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_zoned_date_time_object(epoch_nanoseconds, time_zone, calendar,
		runtime.current_temporal_zoned_date_time_prototype())
}

fn (mut runtime Runtime) temporal_zoned_date_time_constructor_time_zone(value Value) !Value {
	if value.kind != .str {
		return runtime.throw_type_error('Temporal.ZonedDateTime timeZone must be a string')
	}
	if _ := temporal_iso_date_time_time_zone_id(value.text) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	id := temporal_time_zone_string_id(value.text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	return string_value(id)
}

fn (mut runtime Runtime) temporal_zoned_date_time_constructor_calendar(value Value) !Value {
	if value.kind == .undefined {
		return string_value('iso8601')
	}
	if value.kind != .str {
		return runtime.throw_type_error('Temporal.ZonedDateTime calendar must be a string')
	}
	if temporal_ascii_equals_ignore_case(value.text, 'iso8601') {
		return string_value('iso8601')
	}
	runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime calendar is invalid')
	return undefined_value()
}

fn temporal_ascii_equals_ignore_case(text string, expected string) bool {
	if text.len != expected.len {
		return false
	}
	for index := 0; index < text.len; index++ {
		mut ch := text[index]
		if ch >= `A` && ch <= `Z` {
			ch += 32
		}
		if ch != expected[index] {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) temporal_zoned_date_time_construct_values_with_new_target(values []Value, target Value, new_target Value) !Value {
	result := runtime.temporal_zoned_date_time_construct_values(values)!
	if runtime.throwing {
		return result
	}
	return runtime.reflect_apply_new_target(result, target, new_target)!
}

fn (mut runtime Runtime) temporal_zoned_date_time_from_values(args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .object && value.text == temporal_zoned_date_time_name {
		_ := runtime.temporal_zoned_date_time_from_options(args)!
		if runtime.throwing {
			return undefined_value()
		}
		epoch_nanoseconds := value.hidden['epochNanoseconds'] or { undefined_value() }
		time_zone := value.hidden['timeZone'] or { string_value('UTC') }
		calendar := value.hidden['calendar'] or { string_value('iso8601') }
		return runtime.temporal_zoned_date_time_object(epoch_nanoseconds, time_zone, calendar,
			runtime.current_temporal_zoned_date_time_prototype())
	}
	if is_ecmascript_object_value(value) {
		raw := runtime.temporal_zoned_date_time_raw_bag(value)!
		if runtime.throwing {
			return undefined_value()
		}
		options := runtime.temporal_zoned_date_time_from_options(args)!
		if runtime.throwing {
			return undefined_value()
		}
		resolved := runtime.temporal_zoned_date_time_resolved_bag_from_raw(raw, options)!
		if runtime.throwing {
			return undefined_value()
		}
		return runtime.temporal_zoned_date_time_object(bigint_value(resolved.epoch_nanoseconds),
			string_value(resolved.time_zone), string_value(resolved.calendar),
			runtime.current_temporal_zoned_date_time_prototype())
	}
	if value.kind != .str {
		return runtime.throw_type_error('Temporal.ZonedDateTime.from value must be a string or ZonedDateTime')
	}
	parts := runtime.temporal_zoned_date_time_string_preflight_parts(value.text)!
	if runtime.throwing {
		return undefined_value()
	}
	options := runtime.temporal_zoned_date_time_from_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	epoch_nanoseconds := runtime.temporal_zoned_date_time_epoch_nanoseconds_from_string_parts(value.text,
		parts, options.offset)!
	if runtime.throwing {
		return undefined_value()
	}
	time_zone := temporal_zoned_date_time_string_time_zone_id(value.text) or { 'UTC' }
	return runtime.temporal_zoned_date_time_object(bigint_value(epoch_nanoseconds),
		string_value(time_zone), string_value('iso8601'),
		runtime.current_temporal_zoned_date_time_prototype())
}

fn temporal_zoned_date_time_epoch_nanoseconds_text(parts TemporalRelativeToStringParts) string {
	seconds := temporal_relative_to_unix_epoch_second(parts)
	return bigint_decimal_add_text(bigint_decimal_mul_text(seconds.str(), '1000000000'),
		parts.nanosecond.str())
}

fn temporal_zoned_date_time_zone_name_from_string(text string) string {
	start := text.index('[') or { return 'UTC' }
	end_relative := text[start + 1..].index(']') or { return 'UTC' }
	name := text[start + 1..start + 1 + end_relative]
	if name.starts_with('u-ca=') || name == '' {
		return 'UTC'
	}
	return name
}

fn (mut runtime Runtime) temporal_zoned_date_time_object(epoch_nanoseconds Value, time_zone Value, calendar Value, prototype Value) Value {
	mut hidden := {
		'epochNanoseconds': epoch_nanoseconds
		'timeZone':         time_zone
		'calendar':         calendar
	}
	temporal_zoned_date_time_cache_local_fields(mut hidden)
	return runtime.object_value_with_identity(object_value_with_shallow_prototype({}, hidden,
		prototype, temporal_zoned_date_time_name))
}

fn (mut runtime Runtime) current_temporal_zoned_date_time_prototype() Value {
	temporal := runtime.lookup('Temporal') or {
		return builtin_temporal_zoned_date_time_prototype_reference()
	}
	constructor := runtime.object_get_property_value(temporal, 'ZonedDateTime') or {
		return builtin_temporal_zoned_date_time_prototype_reference()
	}
	prototype := runtime.object_get_property_value(constructor, 'prototype') or {
		return builtin_temporal_zoned_date_time_prototype_reference()
	}
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return builtin_temporal_zoned_date_time_prototype_reference()
}

fn (mut runtime Runtime) call_temporal_zoned_date_time_prototype_native_values(func Value, receiver Value, _args []Value) !Value {
	if _ := temporal_zoned_date_time_epoch_nanoseconds_bigint(receiver) {
		// Valid Temporal.ZonedDateTime receiver, including subclasses.
	} else {
		return runtime.throw_type_error('${func.text} receiver is not a Temporal.ZonedDateTime')
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.toPlainDateTime' {
		return runtime.temporal_zoned_date_time_to_plain_date_time_value(receiver)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.toJSON'
		|| func.text == '${temporal_zoned_date_time_name}.prototype.toLocaleString' {
		return runtime.temporal_zoned_date_time_to_json_value(receiver)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.toString' {
		return runtime.temporal_zoned_date_time_to_string_value(receiver, _args)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.toInstant' {
		return runtime.temporal_zoned_date_time_to_instant_value(receiver)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.toPlainDate' {
		return runtime.temporal_zoned_date_time_to_plain_date_value(receiver)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.toPlainTime' {
		return runtime.temporal_zoned_date_time_to_plain_time_value(receiver)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.with' {
		return runtime.temporal_zoned_date_time_with_value(receiver, _args)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.withCalendar' {
		return runtime.temporal_zoned_date_time_with_calendar_value(receiver, _args)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.withTimeZone' {
		return runtime.temporal_zoned_date_time_with_time_zone_value(receiver, _args)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.equals' {
		return runtime.temporal_zoned_date_time_equals_value(receiver, _args)!
	}
	if func.text == '${temporal_zoned_date_time_name}.prototype.valueOf' {
		return runtime.throw_type_error('Temporal.ZonedDateTime cannot be converted to a primitive')
	}
	method := func.text.all_after('${temporal_zoned_date_time_name}.prototype.get.')
	return match method {
		'calendarId' {
			temporal_calendar_id_value(receiver)
		}
		'timeZoneId' {
			temporal_zoned_date_time_zone_id_value(receiver)
		}
		'epochMilliseconds' {
			temporal_zoned_date_time_epoch_milliseconds_value(receiver)
		}
		'epochNanoseconds' {
			temporal_zoned_date_time_epoch_nanoseconds_value(receiver)
		}
		'monthCode' {
			temporal_zoned_date_time_month_code_value(receiver)
		}
		'year', 'month', 'day', 'hour', 'minute', 'second', 'millisecond', 'microsecond',
		'nanosecond' {
			temporal_zoned_date_time_local_field_value(receiver, method)
		}
		'offset' {
			temporal_zoned_date_time_offset_value(receiver)
		}
		'offsetNanoseconds' {
			temporal_zoned_date_time_offset_nanoseconds_value(receiver)
		}
		'dayOfWeek', 'dayOfYear', 'daysInWeek', 'daysInMonth', 'daysInYear', 'monthsInYear',
		'inLeapYear', 'weekOfYear', 'yearOfWeek', 'era', 'eraYear' {
			temporal_zoned_date_time_iso_calendar_field_value(receiver, method)
		}
		'hoursInDay' {
			runtime.temporal_zoned_date_time_hours_in_day_value(receiver)!
		}
		else {
			error('unsupported ${func.text}')
		}
	}
}

fn temporal_zoned_date_time_zone_id_value(value Value) Value {
	time_zone := value.hidden['timeZone'] or { return string_value('UTC') }
	if time_zone.kind == .str {
		return time_zone
	}
	return string_value('UTC')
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
