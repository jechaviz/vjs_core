module veloscript_core

struct TemporalPlainTimeFromOptions {
	overflow string = 'constrain'
}

fn (mut runtime Runtime) temporal_plain_time_from_values(args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	options := runtime.temporal_plain_time_from_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	parts := runtime.to_temporal_plain_time_parts(value, options)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_plain_time_object(parts,
		runtime.current_temporal_plain_time_prototype())
}

fn (mut runtime Runtime) temporal_plain_time_compare_values(args []Value) !Value {
	left := if args.len > 0 { args[0] } else { undefined_value() }
	right := if args.len > 1 { args[1] } else { undefined_value() }
	left_parts := runtime.to_temporal_plain_time_parts(left, TemporalPlainTimeFromOptions{})!
	if runtime.throwing {
		return undefined_value()
	}
	right_parts := runtime.to_temporal_plain_time_parts(right, TemporalPlainTimeFromOptions{})!
	if runtime.throwing {
		return undefined_value()
	}
	left_time := temporal_plain_time_day_nanoseconds(left_parts)
	right_time := temporal_plain_time_day_nanoseconds(right_parts)
	if left_time < right_time {
		return number_value(-1)
	}
	if left_time > right_time {
		return number_value(1)
	}
	return number_value(0)
}

fn (mut runtime Runtime) to_temporal_plain_time_parts(value Value, options TemporalPlainTimeFromOptions) !TemporalPlainTimeParts {
	if value.kind == .object && value.text == temporal_plain_time_name {
		if parts := temporal_plain_time_parts(value) {
			return parts
		}
	}
	if value.kind == .str {
		return runtime.temporal_plain_time_parts_from_string(value.text)!
	}
	if is_ecmascript_object_value(value) {
		return runtime.temporal_plain_time_parts_from_object(value, options)!
	}
	runtime.throw_type_error('Temporal.PlainTime value expected')
	return TemporalPlainTimeParts{}
}

fn (mut runtime Runtime) temporal_plain_time_from_options(args []Value) !TemporalPlainTimeFromOptions {
	value := if args.len > 1 { args[1] } else { undefined_value() }
	return runtime.temporal_plain_time_options_from_value(value, 'Temporal.PlainTime.from')!
}

fn (mut runtime Runtime) temporal_plain_time_options_from_value(value Value, context string) !TemporalPlainTimeFromOptions {
	if value.kind == .undefined {
		return TemporalPlainTimeFromOptions{}
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('${context} options must be an object')
		return TemporalPlainTimeFromOptions{}
	}
	overflow := runtime.temporal_plain_time_string_option(value, 'overflow', [
		'constrain',
		'reject',
	], 'constrain', context)!
	if runtime.throwing {
		return TemporalPlainTimeFromOptions{}
	}
	return TemporalPlainTimeFromOptions{
		overflow: overflow
	}
}

fn (mut runtime Runtime) temporal_plain_time_string_option(options Value, name string, allowed []string, default_value string, context string) !string {
	value := runtime.object_get_property_value(options, name)!
	if runtime.throwing || value.kind == .undefined {
		return default_value
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	if text !in allowed {
		runtime.throw_js_error('RangeError', '${context} ${name} is invalid')
		return ''
	}
	return text
}

fn (mut runtime Runtime) temporal_plain_time_parts_from_object(value Value, options TemporalPlainTimeFromOptions) !TemporalPlainTimeParts {
	hour := runtime.temporal_plain_time_optional_int_field(value, 'hour')!
	minute := runtime.temporal_plain_time_optional_int_field(value, 'minute')!
	second := runtime.temporal_plain_time_optional_int_field(value, 'second')!
	millisecond := runtime.temporal_plain_time_optional_int_field(value, 'millisecond')!
	microsecond := runtime.temporal_plain_time_optional_int_field(value, 'microsecond')!
	nanosecond := runtime.temporal_plain_time_optional_int_field(value, 'nanosecond')!
	runtime.temporal_plain_time_validate_calendar_field(value)!
	if runtime.throwing {
		return TemporalPlainTimeParts{}
	}
	return runtime.temporal_plain_time_parts_with_overflow(TemporalPlainTimeParts{
		hour:        hour
		minute:      minute
		second:      second
		millisecond: millisecond
		microsecond: microsecond
		nanosecond:  nanosecond
	}, options.overflow)!
}

fn (mut runtime Runtime) temporal_plain_time_optional_int_field(value Value, name string) !int {
	field := runtime.object_get_property_value(value, name)!
	if runtime.throwing || field.kind == .undefined {
		return 0
	}
	return runtime.temporal_plain_time_int_value(field, name)!
}

fn (mut runtime Runtime) temporal_plain_time_int_value(value Value, name string) !int {
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0
	}
	if !is_finite_number(number) || !is_integer_number(number) {
		runtime.throw_js_error('RangeError', 'Temporal.PlainTime ${name} must be an integer')
		return 0
	}
	return int(number)
}

fn (mut runtime Runtime) temporal_plain_time_validate_calendar_field(value Value) ! {
	calendar := runtime.object_get_property_value(value, 'calendar')!
	if runtime.throwing || calendar.kind == .undefined {
		return
	}
	text := runtime.to_js_string_value(calendar)!
	if runtime.throwing {
		return
	}
	if !temporal_ascii_equals_ignore_case(text, 'iso8601') {
		runtime.throw_js_error('RangeError', 'Temporal.PlainTime calendar is invalid')
	}
}

fn (mut runtime Runtime) temporal_plain_time_parts_with_overflow(parts TemporalPlainTimeParts, overflow string) !TemporalPlainTimeParts {
	if temporal_plain_time_parts_valid(parts) {
		return parts
	}
	if overflow == 'constrain' {
		return TemporalPlainTimeParts{
			hour:        temporal_zoned_date_time_constrain_int(parts.hour, 0, 23)
			minute:      temporal_zoned_date_time_constrain_int(parts.minute, 0, 59)
			second:      temporal_zoned_date_time_constrain_int(parts.second, 0, 59)
			millisecond: temporal_zoned_date_time_constrain_int(parts.millisecond, 0, 999)
			microsecond: temporal_zoned_date_time_constrain_int(parts.microsecond, 0, 999)
			nanosecond:  temporal_zoned_date_time_constrain_int(parts.nanosecond, 0, 999)
		}
	}
	runtime.throw_js_error('RangeError', 'Temporal.PlainTime fields out of range')
	return TemporalPlainTimeParts{}
}

fn (mut runtime Runtime) temporal_plain_time_parts_from_string(text string) !TemporalPlainTimeParts {
	parts := parse_temporal_plain_time_string(text) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.PlainTime string')
		return TemporalPlainTimeParts{}
	}
	return parts
}

fn parse_temporal_plain_time_string(text string) ?TemporalPlainTimeParts {
	time_text := temporal_plain_time_extract_time_text(text) or { return none }
	core := temporal_plain_time_strip_suffix(time_text) or { return none }
	return parse_temporal_plain_time_core(core)
}

fn temporal_plain_time_extract_time_text(text string) ?string {
	separator := temporal_plain_time_date_time_separator_index(text)
	if separator >= 0 {
		if separator + 1 >= text.len {
			return none
		}
		return text[separator + 1..]
	}
	return text
}

fn temporal_plain_time_date_time_separator_index(text string) int {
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

fn temporal_plain_time_strip_suffix(text string) ?string {
	end := temporal_zone_designator_index(text)
	if end < 0 {
		return text
	}
	if end == 0 {
		return none
	}
	suffix := text[end..]
	if suffix.starts_with('[') {
		if !temporal_annotation_tail_valid(suffix) {
			return none
		}
		return text[..end]
	}
	if suffix[0] == `Z` || suffix[0] == `z` {
		return none
	}
	bracket := suffix.index('[') or { -1 }
	offset := if bracket >= 0 { suffix[..bracket] } else { suffix }
	if !temporal_utc_offset_string_valid(offset) {
		return none
	}
	if bracket >= 0 && !temporal_annotation_tail_valid(suffix[bracket..]) {
		return none
	}
	return text[..end]
}

fn parse_temporal_plain_time_core(text string) ?TemporalPlainTimeParts {
	if text.len < 4 || !temporal_two_digit_range(text, 0, 23) {
		return none
	}
	if text.len >= 5 && text[2] == `:` {
		return parse_temporal_plain_time_colon(text)
	}
	return parse_temporal_plain_time_compact(text)
}

fn parse_temporal_plain_time_colon(text string) ?TemporalPlainTimeParts {
	if text.len < 5 || text[2] != `:` || !temporal_two_digit_range(text, 3, 59) {
		return none
	}
	hour := temporal_two_digit_value(text, 0)
	minute := temporal_two_digit_value(text, 3)
	if text.len == 5 {
		return TemporalPlainTimeParts{
			hour:   hour
			minute: minute
		}
	}
	if text.len < 8 || text[5] != `:` || !temporal_two_digit_range(text, 6, 59) {
		return none
	}
	second := temporal_two_digit_value(text, 6)
	if text.len == 8 {
		return TemporalPlainTimeParts{
			hour:   hour
			minute: minute
			second: second
		}
	}
	nanosecond := parse_temporal_plain_time_fraction(text, 8) or { return none }
	return TemporalPlainTimeParts{
		hour:        hour
		minute:      minute
		second:      second
		millisecond: nanosecond / 1000000
		microsecond: (nanosecond / 1000) % 1000
		nanosecond:  nanosecond % 1000
	}
}

fn parse_temporal_plain_time_compact(text string) ?TemporalPlainTimeParts {
	if text.len < 4 || !temporal_two_digit_range(text, 0, 23)
		|| !temporal_two_digit_range(text, 2, 59) {
		return none
	}
	hour := temporal_two_digit_value(text, 0)
	minute := temporal_two_digit_value(text, 2)
	if text.len == 4 {
		return TemporalPlainTimeParts{
			hour:   hour
			minute: minute
		}
	}
	if text.len < 6 || !temporal_two_digit_range(text, 4, 59) {
		return none
	}
	second := temporal_two_digit_value(text, 4)
	if text.len == 6 {
		return TemporalPlainTimeParts{
			hour:   hour
			minute: minute
			second: second
		}
	}
	nanosecond := parse_temporal_plain_time_fraction(text, 6) or { return none }
	return TemporalPlainTimeParts{
		hour:        hour
		minute:      minute
		second:      second
		millisecond: nanosecond / 1000000
		microsecond: (nanosecond / 1000) % 1000
		nanosecond:  nanosecond % 1000
	}
}

fn parse_temporal_plain_time_fraction(text string, separator_index int) ?int {
	if !temporal_fractional_suffix_valid(text, separator_index) {
		return none
	}
	mut nanosecond := 0
	digit_start := separator_index + 1
	digit_count := text.len - digit_start
	for index in 0 .. 9 {
		nanosecond *= 10
		if index < digit_count {
			nanosecond += int(text[digit_start + index]) - int(`0`)
		}
	}
	return nanosecond
}

fn temporal_plain_time_day_nanoseconds(parts TemporalPlainTimeParts) i64 {
	return i64(parts.hour) * temporal_nanoseconds_per_hour +
		i64(parts.minute) * temporal_nanoseconds_per_minute +
		i64(parts.second) * temporal_nanoseconds_per_second +
		i64(parts.millisecond) * temporal_nanoseconds_per_millisecond +
		i64(parts.microsecond) * temporal_nanoseconds_per_microsecond + i64(parts.nanosecond)
}
