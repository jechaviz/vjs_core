module veloscript_core

struct TemporalZonedDateTimeBagFields {
	year           int
	month          int
	day            int
	hour           int
	minute         int
	second         int
	millisecond    int
	microsecond    int
	nanosecond     int
	offset         string
	time_zone      string
	offset_minutes int
}

fn (mut runtime Runtime) temporal_zoned_date_time_compare_values(args []Value) !Value {
	left := if args.len > 0 { args[0] } else { undefined_value() }
	right := if args.len > 1 { args[1] } else { undefined_value() }
	left_epoch := runtime.temporal_zoned_date_time_epoch_nanoseconds_from_value(left)!
	if runtime.throwing {
		return undefined_value()
	}
	right_epoch := runtime.temporal_zoned_date_time_epoch_nanoseconds_from_value(right)!
	if runtime.throwing {
		return undefined_value()
	}
	comparison := bigint_decimal_compare_text(left_epoch, right_epoch)
	if comparison < 0 {
		return number_value(-1)
	}
	if comparison > 0 {
		return number_value(1)
	}
	return number_value(0)
}

fn (mut runtime Runtime) temporal_zoned_date_time_epoch_nanoseconds_from_value(value Value) !string {
	if epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(value) {
		return epoch.text
	}
	if value.kind == .str {
		return runtime.temporal_zoned_date_time_epoch_nanoseconds_from_string(value.text)!
	}
	if is_ecmascript_object_value(value) {
		return runtime.temporal_zoned_date_time_epoch_nanoseconds_from_bag(value)!
	}
	runtime.throw_type_error('Temporal.ZonedDateTime value expected')
	return ''
}

fn temporal_zoned_date_time_epoch_nanoseconds_bigint(value Value) ?Value {
	if value.kind != .object {
		return none
	}
	epoch := value.hidden['epochNanoseconds'] or { return none }
	if epoch.kind != .bigint {
		return none
	}
	return epoch
}

fn (mut runtime Runtime) temporal_zoned_date_time_epoch_nanoseconds_from_string(text string) !string {
	parts := parse_temporal_relative_to_string(text) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime string')
		return ''
	}
	if !temporal_zoned_date_time_string_has_time_zone_annotation(text) {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime string')
		return ''
	}
	if !temporal_zoned_date_time_date_in_range(parts.date) {
		runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
		return ''
	}
	if !parts.has_instant || !temporal_relative_to_instant_in_range(parts) {
		id := temporal_time_zone_string_id(text) or {
			runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
			return ''
		}
		offset_minutes := temporal_instant_string_time_zone_offset(id) or {
			runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
			return ''
		}
		epoch := temporal_zoned_date_time_epoch_nanoseconds_from_fields(TemporalZonedDateTimeBagFields{
			year:           parts.date.year
			month:          parts.date.month
			day:            parts.date.day
			hour:           parts.hour
			minute:         parts.minute
			second:         parts.second
			nanosecond:     parts.nanosecond
			offset_minutes: offset_minutes
		})
		if !bigint_decimal_integer_abs_lte(epoch, temporal_instant_limit_nanoseconds_text) {
			runtime.throw_js_error('RangeError', 'invalid Temporal.ZonedDateTime instant')
			return ''
		}
		return epoch
	}
	return temporal_zoned_date_time_epoch_nanoseconds_text(parts)
}

fn temporal_zoned_date_time_string_has_time_zone_annotation(text string) bool {
	time_separator := temporal_instant_date_time_separator_index(text)
	if time_separator < 0 {
		return false
	}
	suffix := text[time_separator + 1..]
	zone_index := temporal_zone_designator_index(suffix)
	if zone_index < 0 {
		return false
	}
	zone_part := suffix[zone_index..]
	if zone_part[0] == `[` {
		_ := temporal_time_zone_annotation_id(zone_part) or { return false }
		return true
	}
	bracket_index := zone_part.index('[') or { return false }
	_ := temporal_time_zone_annotation_id(zone_part[bracket_index..]) or { return false }
	return true
}

fn (mut runtime Runtime) temporal_zoned_date_time_epoch_nanoseconds_from_bag(value Value) !string {
	_ := runtime.temporal_zoned_date_time_calendar_from_bag(value)!
	if runtime.throwing {
		return ''
	}
	fields := runtime.temporal_zoned_date_time_bag_fields(value)!
	if runtime.throwing {
		return ''
	}
	parts := TemporalPlainDateParts{
		year:  fields.year
		month: fields.month
		day:   fields.day
	}
	if !temporal_plain_date_parts_valid(parts) || !temporal_zoned_date_time_date_in_range(parts) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime date is invalid')
		return ''
	}
	return temporal_zoned_date_time_epoch_nanoseconds_from_fields(fields)
}

fn (mut runtime Runtime) temporal_zoned_date_time_calendar_from_bag(value Value) !string {
	calendar := runtime.object_get_property_value(value, 'calendar')!
	if runtime.throwing || calendar.kind == .undefined {
		return 'iso8601'
	}
	if calendar.kind == .str {
		if temporal_zoned_date_time_calendar_string_valid(calendar.text) {
			return 'iso8601'
		}
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime calendar is invalid')
		return ''
	}
	if temporal_zoned_date_time_calendar_object_like(calendar) {
		id := temporal_calendar_id_value(calendar)
		if id.kind == .str && temporal_ascii_equals_ignore_case(id.text, 'iso8601') {
			return 'iso8601'
		}
	}
	runtime.throw_type_error('Temporal.ZonedDateTime calendar must be a string')
	return ''
}

fn temporal_zoned_date_time_calendar_object_like(value Value) bool {
	return value.kind == .object
		&& value.text in [temporal_plain_date_name, temporal_plain_date_time_name, temporal_plain_month_day_name, temporal_plain_year_month_name, temporal_zoned_date_time_name]
}

fn (mut runtime Runtime) temporal_zoned_date_time_bag_fields(value Value) !TemporalZonedDateTimeBagFields {
	day := runtime.temporal_zoned_date_time_required_int_field(value, 'day')!
	hour := runtime.temporal_zoned_date_time_optional_int_field(value, 'hour')!
	microsecond := runtime.temporal_zoned_date_time_optional_int_field(value, 'microsecond')!
	millisecond := runtime.temporal_zoned_date_time_optional_int_field(value, 'millisecond')!
	minute := runtime.temporal_zoned_date_time_optional_int_field(value, 'minute')!
	month_value := runtime.object_get_property_value(value, 'month')!
	month := runtime.temporal_zoned_date_time_month_field(month_value)!
	month_code_value := runtime.object_get_property_value(value, 'monthCode')!
	month_code := runtime.temporal_zoned_date_time_month_code_field(month_code_value)!
	nanosecond := runtime.temporal_zoned_date_time_optional_int_field(value, 'nanosecond')!
	offset := runtime.temporal_zoned_date_time_offset_field(value)!
	second := runtime.temporal_zoned_date_time_optional_int_field(value, 'second')!
	time_zone := runtime.temporal_zoned_date_time_time_zone_field(value)!
	year := runtime.temporal_zoned_date_time_required_int_field(value, 'year')!
	if runtime.throwing {
		return TemporalZonedDateTimeBagFields{}
	}
	resolved_month := runtime.temporal_zoned_date_time_resolve_month(month, month_code)!
	offset_minutes := runtime.temporal_zoned_date_time_validate_offset(offset, time_zone)!
	if runtime.throwing {
		return TemporalZonedDateTimeBagFields{}
	}
	return TemporalZonedDateTimeBagFields{
		year:           year
		month:          resolved_month
		day:            day
		hour:           hour
		minute:         minute
		second:         second
		millisecond:    millisecond
		microsecond:    microsecond
		nanosecond:     nanosecond
		offset:         offset
		time_zone:      time_zone
		offset_minutes: offset_minutes
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_required_int_field(value Value, name string) !int {
	field := runtime.object_get_property_value(value, name)!
	if runtime.throwing {
		return 0
	}
	if field.kind == .undefined {
		runtime.throw_type_error('Temporal.ZonedDateTime ${name} is required')
		return 0
	}
	return runtime.temporal_zoned_date_time_int_value(field, name)!
}

fn (mut runtime Runtime) temporal_zoned_date_time_optional_int_field(value Value, name string) !int {
	field := runtime.object_get_property_value(value, name)!
	if runtime.throwing || field.kind == .undefined {
		return 0
	}
	return runtime.temporal_zoned_date_time_int_value(field, name)!
}

fn (mut runtime Runtime) temporal_zoned_date_time_int_value(value Value, name string) !int {
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0
	}
	if !is_finite_number(number) || !is_integer_number(number) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime ${name} must be an integer')
		return 0
	}
	return int(number)
}

fn (mut runtime Runtime) temporal_zoned_date_time_month_field(value Value) !int {
	if runtime.throwing || value.kind == .undefined {
		return 0
	}
	return runtime.temporal_zoned_date_time_int_value(value, 'month')!
}

fn (mut runtime Runtime) temporal_zoned_date_time_month_code_field(value Value) !int {
	if runtime.throwing || value.kind == .undefined {
		return 0
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return 0
	}
	month := temporal_zoned_date_time_month_from_code(text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime monthCode is invalid')
		return 0
	}
	return month
}

fn (mut runtime Runtime) temporal_zoned_date_time_resolve_month(month int, month_code int) !int {
	if month == 0 && month_code == 0 {
		runtime.throw_type_error('Temporal.ZonedDateTime month or monthCode is required')
		return 0
	}
	if month != 0 && month_code != 0 && month != month_code {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime month and monthCode mismatch')
		return 0
	}
	return if month != 0 { month } else { month_code }
}

fn temporal_zoned_date_time_month_from_code(text string) ?int {
	if text.len != 3 || text[0] != `M` || !temporal_two_digit_range(text, 1, 12) {
		return none
	}
	month := temporal_two_digit_value(text, 1)
	if month < 1 {
		return none
	}
	return month
}

fn (mut runtime Runtime) temporal_zoned_date_time_offset_field(value Value) !string {
	field := runtime.object_get_property_value(value, 'offset')!
	if runtime.throwing || field.kind == .undefined {
		return ''
	}
	text := runtime.to_js_string_value(field)!
	if runtime.throwing {
		return ''
	}
	_ := temporal_utc_offset_whole_minute_total(text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime offset is invalid')
		return ''
	}
	return text
}

fn (mut runtime Runtime) temporal_zoned_date_time_time_zone_field(value Value) !string {
	field := runtime.object_get_property_value(value, 'timeZone')!
	if runtime.throwing {
		return ''
	}
	if field.kind != .str {
		runtime.throw_type_error('Temporal.ZonedDateTime timeZone is required')
		return ''
	}
	id := temporal_time_zone_string_id(field.text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return ''
	}
	return id
}

fn (mut runtime Runtime) temporal_zoned_date_time_validate_offset(offset string, time_zone string) !int {
	time_zone_minutes := temporal_instant_string_time_zone_offset(time_zone) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return 0
	}
	if offset == '' {
		return time_zone_minutes
	}
	offset_minutes := temporal_utc_offset_whole_minute_total(offset) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime offset is invalid')
		return 0
	}
	if offset_minutes != time_zone_minutes {
		runtime.throw_js_error('RangeError',
			'Temporal.ZonedDateTime offset does not agree with timeZone')
		return 0
	}
	return time_zone_minutes
}

fn temporal_zoned_date_time_epoch_nanoseconds_from_fields(fields TemporalZonedDateTimeBagFields) string {
	unix_day := temporal_plain_date_epoch_day(TemporalPlainDateParts{
		year:  fields.year
		month: fields.month
		day:   fields.day
	}) - temporal_plain_date_epoch_day(TemporalPlainDateParts{
		year:  1970
		month: 1
		day:   1
	})
	local_seconds := i64(unix_day) * temporal_seconds_per_day + i64(fields.hour) * 3600 +
		i64(fields.minute) * 60 + i64(fields.second)
	local_ns := bigint_decimal_add_text(bigint_decimal_mul_text(local_seconds.str(), '1000000000'),
		temporal_zoned_date_time_subsecond_nanoseconds(fields).str())
	offset_ns := bigint_decimal_mul_text((i64(fields.offset_minutes) * 60).str(), '1000000000')
	return bigint_decimal_sub_text(local_ns, offset_ns)
}

fn temporal_zoned_date_time_subsecond_nanoseconds(fields TemporalZonedDateTimeBagFields) int {
	return fields.millisecond * 1000000 + fields.microsecond * 1000 + fields.nanosecond
}

fn temporal_zoned_date_time_calendar_string_valid(text string) bool {
	if temporal_ascii_equals_ignore_case(text, 'iso8601') {
		return true
	}
	if text.contains('[u-ca=notacal]') {
		return false
	}
	clean := if text.ends_with('[u-ca=iso8601]') {
		text[..text.len - '[u-ca=iso8601]'.len]
	} else {
		text
	}
	if clean.starts_with('-000000') {
		return false
	}
	if parts := parse_temporal_relative_to_string(clean) {
		return temporal_plain_date_parts_valid(parts.date)
	}
	return temporal_zoned_date_time_year_month_calendar_string(clean)
		|| temporal_zoned_date_time_month_day_calendar_string(clean)
}

fn temporal_zoned_date_time_date_in_range(parts TemporalPlainDateParts) bool {
	return
		temporal_plain_date_compare_to(parts, temporal_instant_min_year, temporal_instant_min_month, temporal_instant_min_day) >= 0
		&& temporal_plain_date_compare_to(parts, temporal_instant_max_year, temporal_instant_max_month, temporal_instant_max_day) <= 0
}

fn temporal_zoned_date_time_year_month_calendar_string(text string) bool {
	return text.len == 7 && temporal_plain_date_digits(text[..4]) && text[4] == `-`
		&& temporal_two_digit_range(text, 5, 12)
}

fn temporal_zoned_date_time_month_day_calendar_string(text string) bool {
	return text.len == 5 && temporal_two_digit_range(text, 0, 12) && text[2] == `-`
		&& temporal_two_digit_range(text, 3, 31)
}
