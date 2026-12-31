module vjs_core

const temporal_plain_date_time_native_name = 'Global.Temporal.PlainDateTime'
const temporal_plain_date_time_name = 'Temporal.PlainDateTime'
const temporal_plain_month_day_native_name = 'Global.Temporal.PlainMonthDay'
const temporal_plain_month_day_name = 'Temporal.PlainMonthDay'
const temporal_plain_year_month_native_name = 'Global.Temporal.PlainYearMonth'
const temporal_plain_year_month_name = 'Temporal.PlainYearMonth'

fn builtin_temporal_plain_date_time_constructor() Value {
	prototype := builtin_temporal_plain_date_time_prototype_reference()
	mut hidden := temporal_calendar_carrier_constructor_hidden(temporal_plain_date_time_native_name,
		'PlainDateTime', 9, prototype)
	hidden['compare'] = static_native_function(temporal_plain_date_time_name, 'compare')
	hidden['from'] = static_native_function(temporal_plain_date_time_name, 'from')
	return native_function_value(temporal_plain_date_time_native_name, 0).with_hidden_static_methods(hidden)
}

fn builtin_temporal_plain_month_day_constructor() Value {
	return temporal_calendar_carrier_constructor(temporal_plain_month_day_native_name,
		'PlainMonthDay', 2, builtin_temporal_plain_month_day_prototype_reference())
}

fn builtin_temporal_plain_year_month_constructor() Value {
	return temporal_calendar_carrier_constructor(temporal_plain_year_month_native_name,
		'PlainYearMonth', 2, builtin_temporal_plain_year_month_prototype_reference())
}

fn temporal_calendar_carrier_constructor(native_name string, display_name string, length int, prototype Value) Value {
	hidden := temporal_calendar_carrier_constructor_hidden(native_name, display_name, length,
		prototype)
	return native_function_value(native_name, 0).with_hidden_static_methods(hidden)
}

fn temporal_calendar_carrier_constructor_hidden(native_name string, display_name string, length int, prototype Value) map[string]Value {
	mut hidden := function_with_metadata(native_function_value(native_name, 0), display_name,
		length).hidden.clone()
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return hidden
}

fn builtin_temporal_plain_date_time_prototype_object() Value {
	return temporal_calendar_carrier_prototype('Temporal.PlainDateTime',
		temporal_plain_date_time_name, builtin_object_prototype_object())
}

fn builtin_temporal_plain_date_time_prototype_reference() Value {
	return temporal_calendar_carrier_prototype('Temporal.PlainDateTime',
		temporal_plain_date_time_name, builtin_object_prototype_reference())
}

fn builtin_temporal_plain_month_day_prototype_object() Value {
	return temporal_calendar_carrier_prototype('Temporal.PlainMonthDay',
		temporal_plain_month_day_name, builtin_object_prototype_object())
}

fn builtin_temporal_plain_month_day_prototype_reference() Value {
	return temporal_calendar_carrier_prototype('Temporal.PlainMonthDay',
		temporal_plain_month_day_name, builtin_object_prototype_reference())
}

fn builtin_temporal_plain_year_month_prototype_object() Value {
	return temporal_calendar_carrier_prototype('Temporal.PlainYearMonth',
		temporal_plain_year_month_name, builtin_object_prototype_object())
}

fn builtin_temporal_plain_year_month_prototype_reference() Value {
	return temporal_calendar_carrier_prototype('Temporal.PlainYearMonth',
		temporal_plain_year_month_name, builtin_object_prototype_reference())
}

fn temporal_calendar_carrier_prototype(constructor_name string, tag string, object_prototype Value) Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': global_native_function(constructor_name)
		tag_key:       string_value(tag)
	}
	hidden[accessor_get_key('calendarId')] = temporal_calendar_carrier_prototype_getter(tag,
		'calendarId')
	if tag == temporal_plain_date_time_name {
		for name in ['add', 'equals', 'round', 'since', 'subtract', 'toJSON', 'toLocaleString',
			'toString', 'until', 'valueOf', 'with', 'withCalendar', 'withPlainTime'] {
			hidden[name] = temporal_calendar_carrier_prototype_method(tag, name,
				temporal_plain_date_time_prototype_method_length(name))
		}
		hidden['toPlainDate'] = temporal_calendar_carrier_prototype_method(tag, 'toPlainDate', 0)
		hidden['toPlainMonthDay'] = temporal_calendar_carrier_prototype_method(tag,
			'toPlainMonthDay', 0)
		hidden['toPlainTime'] = temporal_calendar_carrier_prototype_method(tag, 'toPlainTime', 0)
		hidden['toPlainYearMonth'] = temporal_calendar_carrier_prototype_method(tag,
			'toPlainYearMonth', 0)
		hidden['toZonedDateTime'] = temporal_calendar_carrier_prototype_method(tag,
			'toZonedDateTime', 1)
		for field in temporal_plain_date_time_accessor_names() {
			hidden[accessor_get_key(field)] = temporal_calendar_carrier_prototype_getter(tag, field)
		}
	} else if tag == temporal_plain_month_day_name {
		for field in temporal_plain_month_day_accessor_names() {
			hidden[accessor_get_key(field)] = temporal_calendar_carrier_prototype_getter(tag, field)
		}
		for name in temporal_plain_partial_date_method_names() {
			hidden[name] = temporal_calendar_carrier_prototype_method(tag, name,
				temporal_plain_partial_date_method_length(name))
		}
	} else if tag == temporal_plain_year_month_name {
		for field in temporal_plain_year_month_accessor_names() {
			hidden[accessor_get_key(field)] = temporal_calendar_carrier_prototype_getter(tag, field)
		}
		for name in temporal_plain_partial_date_method_names() {
			hidden[name] = temporal_calendar_carrier_prototype_method(tag, name,
				temporal_plain_partial_date_method_length(name))
		}
	}
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return builtin_object_with_prototype_identity({}, hidden, object_prototype, '${tag}.prototype',
		'${tag}.prototype')
}

fn temporal_plain_date_time_accessor_names() []string {
	return ['year', 'month', 'monthCode', 'day', 'hour', 'minute', 'second', 'millisecond',
		'microsecond', 'nanosecond', 'era', 'eraYear', 'dayOfWeek', 'dayOfYear', 'weekOfYear',
		'yearOfWeek', 'daysInWeek', 'daysInMonth', 'daysInYear', 'monthsInYear', 'inLeapYear']
}

fn temporal_plain_month_day_accessor_names() []string {
	return ['monthCode', 'day']
}

fn temporal_plain_year_month_accessor_names() []string {
	return ['year', 'month', 'monthCode', 'era', 'eraYear', 'daysInMonth', 'daysInYear',
		'monthsInYear', 'inLeapYear']
}

fn temporal_plain_partial_date_method_names() []string {
	return ['equals', 'toJSON', 'toLocaleString', 'toString', 'valueOf']
}

fn temporal_plain_partial_date_method_length(name string) int {
	return match name {
		'equals' { 1 }
		else { 0 }
	}
}

fn temporal_plain_date_time_prototype_method_length(name string) int {
	return match name {
		'add', 'equals', 'round', 'since', 'subtract', 'until', 'with', 'withCalendar' { 1 }
		else { 0 }
	}
}

fn temporal_calendar_carrier_prototype_getter(tag string, name string) Value {
	return function_with_metadata(native_function_value('${tag}.prototype.get.${name}', 0),
		'get ${name}', 0)
}

fn temporal_calendar_carrier_prototype_method(tag string, name string, length int) Value {
	return function_with_metadata(native_function_value('${tag}.prototype.${name}', 0), name,
		length)
}

fn is_temporal_calendar_carrier_prototype_native(name string) bool {
	return name.starts_with('${temporal_plain_date_time_name}.prototype.')
		|| name.starts_with('${temporal_plain_month_day_name}.prototype.')
		|| name.starts_with('${temporal_plain_year_month_name}.prototype.')
}

fn is_temporal_plain_date_time_static_native(name string) bool {
	return name.starts_with('${temporal_plain_date_time_name}.')
}

fn temporal_plain_date_time_static_length(method string) int {
	return match method {
		'compare' { 2 }
		'from' { 1 }
		else { 0 }
	}
}

fn (mut runtime Runtime) call_temporal_plain_date_time_static_values(name string, args []Value) !Value {
	return match name {
		'compare' { runtime.temporal_plain_date_time_compare_values(args)! }
		'from' { runtime.temporal_plain_date_time_from_values(args)! }
		else { error('unsupported ${temporal_plain_date_time_name}.${name}') }
	}
}

fn (mut runtime Runtime) temporal_plain_date_time_construct_values(values []Value) !Value {
	year := runtime.temporal_calendar_carrier_number(values, 0)!
	month := runtime.temporal_calendar_carrier_number(values, 1)!
	day := runtime.temporal_calendar_carrier_number(values, 2)!
	hour := runtime.temporal_calendar_carrier_optional_number(values, 3)!
	minute := runtime.temporal_calendar_carrier_optional_number(values, 4)!
	second := runtime.temporal_calendar_carrier_optional_number(values, 5)!
	millisecond := runtime.temporal_calendar_carrier_optional_number(values, 6)!
	microsecond := runtime.temporal_calendar_carrier_optional_number(values, 7)!
	nanosecond := runtime.temporal_calendar_carrier_optional_number(values, 8)!
	calendar := if values.len > 9 { values[9] } else { string_value('iso8601') }
	return runtime.temporal_calendar_carrier_object({
		'year':        number_value(year)
		'month':       number_value(month)
		'day':         number_value(day)
		'hour':        number_value(hour)
		'minute':      number_value(minute)
		'second':      number_value(second)
		'millisecond': number_value(millisecond)
		'microsecond': number_value(microsecond)
		'nanosecond':  number_value(nanosecond)
		'calendar':    calendar
	}, temporal_plain_date_time_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_date_time_name))
}

fn (mut runtime Runtime) temporal_plain_date_time_from_values(args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .object && value.text == temporal_plain_date_time_name {
		return runtime.temporal_calendar_carrier_object(value.hidden.clone(),
			temporal_plain_date_time_name,
			runtime.current_temporal_calendar_carrier_prototype(temporal_plain_date_time_name))
	}
	if value.kind != .str {
		return runtime.throw_type_error('Temporal.PlainDateTime.from value must be a string')
	}
	parts := parse_temporal_relative_to_string(value.text) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.PlainDateTime string')
		return undefined_value()
	}
	if !temporal_plain_date_parts_valid(parts.date) || !temporal_plain_date_in_range(parts.date) {
		runtime.throw_js_error('RangeError', 'Temporal.PlainDateTime date is invalid')
		return undefined_value()
	}
	return runtime.temporal_calendar_carrier_object({
		'year':        number_value(parts.date.year)
		'month':       number_value(parts.date.month)
		'day':         number_value(parts.date.day)
		'hour':        number_value(parts.hour)
		'minute':      number_value(parts.minute)
		'second':      number_value(parts.second)
		'millisecond': number_value(parts.nanosecond / 1000000)
		'microsecond': number_value((parts.nanosecond / 1000) % 1000)
		'nanosecond':  number_value(parts.nanosecond % 1000)
		'calendar':    string_value('iso8601')
	}, temporal_plain_date_time_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_date_time_name))
}

fn (mut runtime Runtime) temporal_plain_month_day_construct_values(values []Value) !Value {
	month := runtime.temporal_calendar_carrier_number(values, 0)!
	day := runtime.temporal_calendar_carrier_number(values, 1)!
	calendar := if values.len > 2 { values[2] } else { string_value('iso8601') }
	return runtime.temporal_calendar_carrier_object({
		'isoMonth': number_value(month)
		'day':      number_value(day)
		'calendar': calendar
	}, temporal_plain_month_day_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_month_day_name))
}

fn (mut runtime Runtime) temporal_plain_year_month_construct_values(values []Value) !Value {
	year := runtime.temporal_calendar_carrier_number(values, 0)!
	month := runtime.temporal_calendar_carrier_number(values, 1)!
	calendar := if values.len > 2 { values[2] } else { string_value('iso8601') }
	return runtime.temporal_calendar_carrier_object({
		'year':     number_value(year)
		'month':    number_value(month)
		'calendar': calendar
	}, temporal_plain_year_month_name,
		runtime.current_temporal_calendar_carrier_prototype(temporal_plain_year_month_name))
}

fn (mut runtime Runtime) temporal_calendar_carrier_number(values []Value, index int) !f64 {
	value := if index < values.len { values[index] } else { undefined_value() }
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0
	}
	if !is_finite_number(number) || !is_integer_number(number) {
		runtime.throw_js_error('RangeError', 'Temporal value must be an integer')
		return 0
	}
	return number
}

fn (mut runtime Runtime) temporal_calendar_carrier_optional_number(values []Value, index int) !f64 {
	if index >= values.len || values[index].kind == .undefined {
		return 0
	}
	return runtime.temporal_calendar_carrier_number(values, index)
}

fn (mut runtime Runtime) temporal_calendar_carrier_object(hidden map[string]Value, text string, prototype Value) Value {
	// Always a new object: hidden cloned from another instance carries its identity, and the
	// runtime would then take this value as that instance's new state.
	mut own := hidden.clone()
	own.delete(object_identity_key)
	return runtime.object_value_with_identity(object_value_with_prototype({}, own, prototype,
		text))
}

fn (mut runtime Runtime) current_temporal_calendar_carrier_prototype(name string) Value {
	return match name {
		temporal_plain_date_time_name {
			runtime.current_temporal_named_prototype('PlainDateTime',
				builtin_temporal_plain_date_time_prototype_reference())
		}
		temporal_plain_month_day_name {
			runtime.current_temporal_named_prototype('PlainMonthDay',
				builtin_temporal_plain_month_day_prototype_reference())
		}
		temporal_plain_year_month_name {
			runtime.current_temporal_named_prototype('PlainYearMonth',
				builtin_temporal_plain_year_month_prototype_reference())
		}
		else {
			builtin_object_prototype_reference()
		}
	}
}

fn (mut runtime Runtime) current_temporal_named_prototype(name string, default_prototype Value) Value {
	temporal := runtime.lookup('Temporal') or { return default_prototype }
	constructor := runtime.object_get_property_value(temporal, name) or { return default_prototype }
	prototype := runtime.object_get_property_value(constructor, 'prototype') or { return default_prototype }
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return default_prototype
}

fn (mut runtime Runtime) call_temporal_calendar_carrier_prototype_native_values(func Value, receiver Value, _args []Value) !Value {
	if receiver.kind != .object
		|| receiver.text !in [temporal_plain_date_time_name, temporal_plain_month_day_name, temporal_plain_year_month_name] {
		return runtime.throw_type_error('${func.text} receiver is not a Temporal calendar object')
	}
	expected_tag := temporal_calendar_carrier_prototype_expected_tag(func.text)
	if expected_tag != '' && receiver.text != expected_tag {
		return runtime.throw_type_error('${func.text} receiver is not ${expected_tag}')
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.add' {
		return runtime.temporal_plain_date_time_add_or_subtract_value(receiver, _args, 'add')!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.subtract' {
		return runtime.temporal_plain_date_time_add_or_subtract_value(receiver, _args, 'subtract')!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.since' {
		return runtime.temporal_plain_date_time_difference_value(receiver, _args, 'since')!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.until' {
		return runtime.temporal_plain_date_time_difference_value(receiver, _args, 'until')!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.equals' {
		return runtime.temporal_plain_date_time_equals_value(receiver, _args)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.round' {
		return runtime.temporal_plain_date_time_round_value(receiver, _args)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.toString' {
		return runtime.temporal_plain_date_time_to_string_value(receiver, _args)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.toJSON'
		|| func.text == '${temporal_plain_date_time_name}.prototype.toLocaleString' {
		return string_value(temporal_plain_date_time_iso_string(receiver))
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.valueOf' {
		return runtime.throw_type_error('Temporal.PlainDateTime cannot be converted to a primitive')
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.with' {
		return runtime.temporal_plain_date_time_with_value(receiver, _args)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.withCalendar' {
		return runtime.temporal_plain_date_time_with_calendar_value(receiver, _args)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.withPlainTime' {
		return runtime.temporal_plain_date_time_with_plain_time_value(receiver, _args)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.toPlainDate' {
		return runtime.temporal_plain_date_time_to_plain_date_value(receiver)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.toPlainMonthDay' {
		return runtime.temporal_plain_date_time_to_plain_month_day_value(receiver)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.toPlainTime' {
		return runtime.temporal_plain_date_time_to_plain_time_value(receiver)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.toPlainYearMonth' {
		return runtime.temporal_plain_date_time_to_plain_year_month_value(receiver)!
	}
	if func.text == '${temporal_plain_date_time_name}.prototype.toZonedDateTime' {
		return runtime.temporal_plain_date_time_to_zoned_date_time_value(receiver, _args)!
	}
	if temporal_plain_partial_date_method_native(func.text) {
		return runtime.temporal_plain_partial_date_method_value(func, receiver, _args)!
	}
	method := func.text.all_after('.prototype.get.')
	return match method {
		'calendarId' {
			temporal_calendar_id_value(receiver)
		}
		'monthCode' {
			temporal_plain_date_time_month_code_value(receiver)
		}
		'year', 'month', 'day', 'hour', 'minute', 'second', 'millisecond', 'microsecond',
		'nanosecond' {
			temporal_calendar_carrier_hidden_value(receiver, method)
		}
		'dayOfWeek', 'dayOfYear', 'daysInWeek', 'daysInMonth', 'daysInYear', 'monthsInYear',
		'inLeapYear', 'weekOfYear', 'yearOfWeek', 'era', 'eraYear' {
			if receiver.text == temporal_plain_year_month_name {
				temporal_plain_year_month_iso_calendar_field_value(receiver, method)
			} else {
				temporal_plain_date_time_iso_calendar_field_value(receiver, method)
			}
		}
		else {
			error('unsupported ${func.text}')
		}
	}
}

fn temporal_calendar_carrier_prototype_expected_tag(name string) string {
	for tag in [temporal_plain_date_time_name, temporal_plain_month_day_name,
		temporal_plain_year_month_name] {
		if name.starts_with('${tag}.prototype.') {
			return tag
		}
	}
	return ''
}

fn temporal_calendar_id_value(value Value) Value {
	calendar := value.hidden['calendar'] or { return string_value('iso8601') }
	if calendar.kind == .str {
		return calendar
	}
	return string_value('iso8601')
}

fn temporal_calendar_carrier_hidden_value(value Value, name string) Value {
	return value.hidden[name] or { undefined_value() }
}

fn temporal_plain_date_time_month_code_value(value Value) Value {
	month := temporal_calendar_carrier_month_code_month(value)
	if month < 1 || month > 12 {
		return undefined_value()
	}
	return string_value('M${pad_int(month, 2)}')
}

fn temporal_calendar_carrier_month_code_month(value Value) int {
	month := temporal_plain_date_time_hidden_int(value, 'month')
	if month != 0 {
		return month
	}
	return temporal_plain_date_time_hidden_int(value, 'isoMonth')
}

fn temporal_plain_date_time_iso_calendar_field_value(value Value, name string) Value {
	date := TemporalPlainDateParts{
		year:  temporal_plain_date_time_hidden_int(value, 'year')
		month: temporal_plain_date_time_hidden_int(value, 'month')
		day:   temporal_plain_date_time_hidden_int(value, 'day')
	}
	return match name {
		'dayOfWeek' { number_value(temporal_iso_day_of_week(date)) }
		'dayOfYear' { number_value(temporal_plain_date_day_of_year(date.year, date.month, date.day)) }
		'daysInWeek' { number_value(7) }
		'daysInMonth' { number_value(temporal_plain_date_days_in_month(date.year, date.month)) }
		'daysInYear' { number_value(temporal_iso_days_in_year(date.year)) }
		'monthsInYear' { number_value(12) }
		'inLeapYear' { bool_value(temporal_plain_date_is_leap_year(date.year)) }
		'weekOfYear' { number_value(temporal_iso_week_of_year(date).week) }
		'yearOfWeek' { number_value(temporal_iso_week_of_year(date).year) }
		'era', 'eraYear' { undefined_value() }
		else { undefined_value() }
	}
}

fn temporal_plain_year_month_iso_calendar_field_value(value Value, name string) Value {
	year := temporal_plain_date_time_hidden_int(value, 'year')
	month := temporal_plain_date_time_hidden_int(value, 'month')
	return match name {
		'daysInMonth' { number_value(temporal_plain_date_days_in_month(year, month)) }
		'daysInYear' { number_value(temporal_iso_days_in_year(year)) }
		'monthsInYear' { number_value(12) }
		'inLeapYear' { bool_value(temporal_plain_date_is_leap_year(year)) }
		'era', 'eraYear' { undefined_value() }
		else { undefined_value() }
	}
}
