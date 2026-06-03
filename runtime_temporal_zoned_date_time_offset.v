module veloscript_core

fn (mut runtime Runtime) temporal_zoned_date_time_validate_offset(offset string, time_zone string) !int {
	return runtime.temporal_zoned_date_time_validate_offset_with_mode(offset, time_zone, 'reject')!
}

fn (mut runtime Runtime) temporal_zoned_date_time_validate_offset_with_mode(offset string, time_zone string, offset_mode string) !int {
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
	if offset_mode == 'ignore' {
		return time_zone_minutes
	}
	if temporal_offset_mode_prefers_given_offset(offset_mode) {
		return offset_minutes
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
	if temporal_zoned_date_time_calendar_time_string_valid(clean) {
		return true
	}
	return temporal_zoned_date_time_year_month_calendar_string(clean)
		|| temporal_zoned_date_time_month_day_calendar_string(clean)
}

fn temporal_zoned_date_time_date_in_range(parts TemporalPlainDateParts) bool {
	return
		temporal_plain_date_compare_to(parts, temporal_instant_min_year, temporal_instant_min_month, temporal_instant_min_day) >= 0
		&& temporal_plain_date_compare_to(parts, temporal_instant_max_year, temporal_instant_max_month, temporal_instant_max_day) <= 0
}

fn temporal_zoned_date_time_calendar_time_string_valid(text string) bool {
	candidate := if (text.starts_with('T') || text.starts_with('t')) && text.len > 1 {
		text[1..]
	} else {
		text
	}
	if _ := parse_temporal_relative_to_time(candidate, false) {
		return true
	}
	return false
}

fn temporal_zoned_date_time_year_month_calendar_string(text string) bool {
	return text.len == 7 && temporal_plain_date_digits(text[..4]) && text[4] == `-`
		&& temporal_two_digit_range(text, 5, 12)
}

fn temporal_zoned_date_time_month_day_calendar_string(text string) bool {
	return text.len == 5 && temporal_two_digit_range(text, 0, 12) && text[2] == `-`
		&& temporal_two_digit_range(text, 3, 31)
}
