module veloscript_core

const temporal_plain_date_native_name = 'Global.Temporal.PlainDate'
const temporal_plain_date_name = 'Temporal.PlainDate'
const temporal_plain_date_slot_year = '[[Temporal.PlainDate.year]]'
const temporal_plain_date_slot_month = '[[Temporal.PlainDate.month]]'
const temporal_plain_date_slot_day = '[[Temporal.PlainDate.day]]'

struct TemporalPlainDateParts {
	year  int
	month int
	day   int
}

fn builtin_temporal_plain_date_constructor() Value {
	prototype := builtin_temporal_plain_date_prototype_reference()
	mut hidden := function_with_metadata(native_function_value(temporal_plain_date_native_name, 0),
		'PlainDate', 3).hidden.clone()
	hidden['from'] = static_native_function(temporal_plain_date_name, 'from')
	hidden['prototype'] = prototype
	hidden[descriptor_writable_key('length')] = bool_value(false)
	hidden[descriptor_writable_key('name')] = bool_value(false)
	hidden[descriptor_writable_key('prototype')] = bool_value(false)
	hidden[descriptor_configurable_key('prototype')] = bool_value(false)
	return native_function_value(temporal_plain_date_native_name, 0).with_hidden_static_methods(hidden)
}

fn builtin_temporal_plain_date_prototype_object() Value {
	return builtin_object_with_prototype_identity({}, temporal_plain_date_prototype_hidden(),
		builtin_object_prototype_object(), 'Temporal.PlainDate.prototype',
		'Temporal.PlainDate.prototype')
}

fn builtin_temporal_plain_date_prototype_reference() Value {
	return builtin_object_with_prototype_identity({}, temporal_plain_date_prototype_hidden(),
		builtin_object_prototype_reference(), 'Temporal.PlainDate.prototype',
		'Temporal.PlainDate.prototype')
}

fn temporal_plain_date_prototype_hidden() map[string]Value {
	tag_key := property_key(symbol_to_string_tag_value())
	mut hidden := {
		'constructor': global_native_function('Temporal.PlainDate')
		tag_key:       string_value(temporal_plain_date_name)
	}
	hidden[accessor_get_key('calendarId')] = temporal_plain_date_prototype_getter('calendarId')
	for field in temporal_plain_date_accessor_names() {
		hidden[accessor_get_key(field)] = temporal_plain_date_prototype_getter(field)
	}
	hidden[descriptor_writable_key(tag_key)] = bool_value(false)
	return hidden
}

fn temporal_plain_date_accessor_names() []string {
	return ['year', 'month', 'monthCode', 'day']
}

fn temporal_plain_date_prototype_getter(name string) Value {
	return function_with_metadata(native_function_value('${temporal_plain_date_name}.prototype.get.${name}',
		0), 'get ${name}', 0)
}

fn is_temporal_plain_date_prototype_native(name string) bool {
	return name.starts_with('${temporal_plain_date_name}.prototype.')
}

fn is_temporal_plain_date_static_native(name string) bool {
	return name.starts_with('${temporal_plain_date_name}.')
}

fn temporal_plain_date_static_length(method string) int {
	return match method {
		'from' { 1 }
		else { 0 }
	}
}

fn (mut runtime Runtime) call_temporal_plain_date_static_values(name string, args []Value) !Value {
	return match name {
		'from' { runtime.temporal_plain_date_from_values(args)! }
		else { error('unsupported ${temporal_plain_date_name}.${name}') }
	}
}

fn (mut runtime Runtime) temporal_plain_date_construct_values(values []Value) !Value {
	parts := runtime.temporal_plain_date_parts_from_constructor_values(values)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_plain_date_object(parts,
		runtime.current_temporal_plain_date_prototype())
}

fn (mut runtime Runtime) temporal_plain_date_construct_values_with_new_target(values []Value, target Value, new_target Value) !Value {
	result := runtime.temporal_plain_date_construct_values(values)!
	if runtime.throwing {
		return result
	}
	return runtime.reflect_apply_new_target(result, target, new_target)!
}

fn (mut runtime Runtime) temporal_plain_date_from_values(args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	parts := runtime.to_temporal_plain_date_parts(value)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_plain_date_object(parts,
		runtime.current_temporal_plain_date_prototype())
}

fn (mut runtime Runtime) temporal_plain_date_parts_from_constructor_values(values []Value) !TemporalPlainDateParts {
	year := runtime.temporal_plain_date_integer_arg(values, 0, 'year')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	month := runtime.temporal_plain_date_integer_arg(values, 1, 'month')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	day := runtime.temporal_plain_date_integer_arg(values, 2, 'day')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	return runtime.temporal_plain_date_checked_parts(year, month, day)
}

fn (mut runtime Runtime) temporal_plain_date_integer_arg(values []Value, index int, name string) !int {
	value := if index < values.len { values[index] } else { undefined_value() }
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0
	}
	if !is_finite_number(number) || !is_integer_number(number) {
		runtime.throw_js_error('RangeError', 'Temporal.PlainDate ${name} must be an integer')
		return 0
	}
	return int(number)
}

fn (mut runtime Runtime) temporal_plain_date_checked_parts(year int, month int, day int) !TemporalPlainDateParts {
	parts := TemporalPlainDateParts{
		year:  year
		month: month
		day:   day
	}
	if month < 1 || month > 12 {
		runtime.throw_js_error('RangeError', 'Temporal.PlainDate month out of range')
		return TemporalPlainDateParts{}
	}
	month_days := temporal_plain_date_days_in_month(year, month)
	if day < 1 || day > month_days {
		runtime.throw_js_error('RangeError', 'Temporal.PlainDate day out of range')
		return TemporalPlainDateParts{}
	}
	if !temporal_plain_date_in_range(parts) {
		runtime.throw_js_error('RangeError', 'Temporal.PlainDate date out of range')
		return TemporalPlainDateParts{}
	}
	return parts
}

fn (mut runtime Runtime) to_temporal_plain_date_parts(value Value) !TemporalPlainDateParts {
	if value.kind == .str {
		return runtime.temporal_plain_date_parts_from_string(value.text)
	}
	if is_ecmascript_object_value(value) {
		if value.text == temporal_plain_date_name {
			if parts := temporal_plain_date_parts_from_internal_slots(value) {
				return parts
			}
		}
		if value.text == temporal_zoned_date_time_name {
			return temporal_zoned_date_time_plain_date_parts(value) or {
				TemporalPlainDateParts{
					year:  1970
					month: 1
					day:   1
				}
			}
		}
		return runtime.temporal_plain_date_parts_from_object(value)!
	}
	runtime.throw_type_error('Temporal.PlainDate value expected')
	return TemporalPlainDateParts{}
}

fn temporal_plain_date_parts_from_internal_slots(value Value) ?TemporalPlainDateParts {
	year := value.hidden[temporal_plain_date_slot_year] or { return none }
	month := value.hidden[temporal_plain_date_slot_month] or { return none }
	day := value.hidden[temporal_plain_date_slot_day] or { return none }
	if year.kind != .number || month.kind != .number || day.kind != .number {
		return none
	}
	return TemporalPlainDateParts{
		year:  int(year.number)
		month: int(month.number)
		day:   int(day.number)
	}
}

fn (mut runtime Runtime) temporal_plain_date_parts_from_string(text string) !TemporalPlainDateParts {
	parts := parse_temporal_plain_date_string(text) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.PlainDate string')
		return TemporalPlainDateParts{}
	}
	return runtime.temporal_plain_date_checked_parts(parts.year, parts.month, parts.day)
}

fn parse_temporal_plain_date_string(text string) ?TemporalPlainDateParts {
	time_separator := temporal_plain_date_time_separator_index(text)
	if time_separator >= 0 && !temporal_plain_date_time_part_valid(text[time_separator + 1..]) {
		return none
	}
	date_text := if time_separator >= 0 {
		text[..time_separator]
	} else {
		temporal_plain_date_strip_date_annotation(text) or { return none }
	}
	return parse_temporal_plain_date_only(date_text)
}

fn temporal_plain_date_strip_date_annotation(text string) ?string {
	bracket_index := text.index('[') or { return text }
	if !temporal_time_zone_annotation_valid(text[bracket_index..]) {
		return none
	}
	return text[..bracket_index]
}

fn parse_temporal_plain_date_only(text string) ?TemporalPlainDateParts {
	if text.len == 8 && temporal_plain_date_digits(text) {
		return TemporalPlainDateParts{
			year:  text[..4].int()
			month: text[4..6].int()
			day:   text[6..8].int()
		}
	}
	if text.len == 11 && (text[0] == `+` || text[0] == `-`) {
		body := text[1..]
		if !temporal_plain_date_digits(body) {
			return none
		}
		year_abs := body[..6].int()
		if text[0] == `-` && year_abs == 0 {
			return none
		}
		sign := if text[0] == `-` { -1 } else { 1 }
		return TemporalPlainDateParts{
			year:  sign * year_abs
			month: body[6..8].int()
			day:   body[8..10].int()
		}
	}
	return parse_temporal_plain_date_separated(text)
}

fn parse_temporal_plain_date_separated(text string) ?TemporalPlainDateParts {
	mut sign := 1
	mut year_start := 0
	mut year_len := 4
	if text.len > 0 && (text[0] == `+` || text[0] == `-`) {
		sign = if text[0] == `-` { -1 } else { 1 }
		year_start = 1
		year_len = 6
	}
	month_dash := year_start + year_len
	day_dash := month_dash + 3
	if text.len != day_dash + 3 || text[month_dash] != `-` || text[day_dash] != `-` {
		return none
	}
	year_text := text[year_start..month_dash]
	month_text := text[month_dash + 1..day_dash]
	day_text := text[day_dash + 1..]
	if !temporal_plain_date_digits(year_text) || !temporal_plain_date_digits(month_text)
		|| !temporal_plain_date_digits(day_text) {
		return none
	}
	year_abs := year_text.int()
	if sign < 0 && year_abs == 0 {
		return none
	}
	return TemporalPlainDateParts{
		year:  sign * year_abs
		month: month_text.int()
		day:   day_text.int()
	}
}

fn temporal_plain_date_time_separator_index(text string) int {
	for index, ch in text.bytes() {
		if ch == `[` {
			return -1
		}
		if ch == `T` || ch == `t` {
			return index
		}
	}
	return -1
}

fn temporal_plain_date_time_part_valid(text string) bool {
	if text.len == 0 {
		return false
	}
	mut colon_count := 0
	for index, ch in text.bytes() {
		if ch == `:` {
			colon_count++
		} else if ch == `.` {
			if colon_count < 2 {
				return false
			}
		} else if ch == `Z` || ch == `z` {
			return temporal_plain_date_z_suffix_valid(text[index + 1..])
		} else if ch == `+` || ch == `-` {
			return temporal_plain_date_offset_suffix_valid(text[index..])
		} else if ch == `[` {
			return temporal_time_zone_annotation_valid(text[index..])
		}
	}
	return true
}

fn temporal_plain_date_z_suffix_valid(text string) bool {
	return text != '' && temporal_time_zone_annotation_valid(text)
}

fn temporal_plain_date_offset_suffix_valid(text string) bool {
	bracket_index := text.index('[') or {
		_ := temporal_utc_offset_whole_minute_total(text) or { return false }
		return true
	}
	offset := text[..bracket_index]
	annotation := text[bracket_index..]
	_ := temporal_utc_offset_whole_minute_total(offset) or { return false }
	return temporal_time_zone_annotation_valid(annotation)
		&& temporal_utc_offset_matches_annotation(offset, annotation)
}

fn temporal_plain_date_digits(text string) bool {
	for ch in text.bytes() {
		if !is_digit_byte(ch) {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) temporal_plain_date_parts_from_object(value Value) !TemporalPlainDateParts {
	year_value := runtime.object_get_property_value(value, 'year')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	month_value := runtime.object_get_property_value(value, 'month')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	day_value := runtime.object_get_property_value(value, 'day')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	if year_value.kind == .undefined || month_value.kind == .undefined
		|| day_value.kind == .undefined {
		runtime.throw_type_error('Temporal.PlainDate requires year, month, and day')
		return TemporalPlainDateParts{}
	}
	return runtime.temporal_plain_date_parts_from_constructor_values([year_value, month_value,
		day_value])
}

fn (mut runtime Runtime) temporal_plain_date_object(parts TemporalPlainDateParts, prototype Value) Value {
	hidden := {
		temporal_plain_date_slot_year:  number_value(parts.year)
		temporal_plain_date_slot_month: number_value(parts.month)
		temporal_plain_date_slot_day:   number_value(parts.day)
	}
	return runtime.object_value_with_identity(object_value_with_prototype({}, hidden, prototype,
		temporal_plain_date_name))
}

fn (mut runtime Runtime) current_temporal_plain_date_prototype() Value {
	temporal := runtime.lookup('Temporal') or {
		return builtin_temporal_plain_date_prototype_reference()
	}
	constructor := runtime.object_get_property_value(temporal, 'PlainDate') or {
		return builtin_temporal_plain_date_prototype_reference()
	}
	prototype := runtime.object_get_property_value(constructor, 'prototype') or {
		return builtin_temporal_plain_date_prototype_reference()
	}
	if is_object_like_prototype(prototype) {
		return prototype
	}
	return builtin_temporal_plain_date_prototype_reference()
}

fn (mut runtime Runtime) call_temporal_plain_date_prototype_native_values(func Value, receiver Value, _args []Value) !Value {
	if receiver.kind != .object || receiver.text != temporal_plain_date_name {
		return runtime.throw_type_error('${func.text} receiver is not a Temporal.PlainDate')
	}
	method := func.text.all_after('${temporal_plain_date_name}.prototype.get.')
	return match method {
		'calendarId' { string_value('iso8601') }
		'monthCode' { temporal_plain_date_month_code_value(receiver) }
		'year', 'month', 'day' { temporal_plain_date_slot_value(receiver, method) }
		else { error('unsupported ${func.text}') }
	}
}

fn temporal_plain_date_slot_value(value Value, name string) Value {
	slot := match name {
		'year' { temporal_plain_date_slot_year }
		'month' { temporal_plain_date_slot_month }
		'day' { temporal_plain_date_slot_day }
		else { '' }
	}

	return value.hidden[slot] or { undefined_value() }
}

fn temporal_plain_date_month_code_value(value Value) Value {
	month_value := value.hidden[temporal_plain_date_slot_month] or { return undefined_value() }
	if month_value.kind != .number {
		return undefined_value()
	}
	month := int(month_value.number)
	if month < 1 || month > 12 {
		return undefined_value()
	}
	return string_value('M${pad_int(month, 2)}')
}

fn temporal_plain_date_days_in_month(year int, month int) int {
	return match month {
		1, 3, 5, 7, 8, 10, 12 {
			31
		}
		4, 6, 9, 11 {
			30
		}
		else {
			if temporal_plain_date_is_leap_year(year) {
				29
			} else {
				28
			}
		}
	}
}

fn temporal_plain_date_is_leap_year(year int) bool {
	return (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
}
