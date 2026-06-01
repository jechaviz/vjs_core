module veloscript_core

const temporal_seconds_per_day = i64(86400)

struct TemporalRelativeToStringParts {
	date           TemporalPlainDateParts
	hour           int
	minute         int
	second         int
	nanosecond     int
	offset_minutes int
	has_instant    bool
}

fn (mut runtime Runtime) temporal_duration_relative_to_string_parts(text string) !TemporalPlainDateParts {
	parts := parse_temporal_relative_to_string(text) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.Duration.compare relativeTo string')
		return TemporalPlainDateParts{}
	}
	if !temporal_plain_date_parts_valid(parts.date) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare relativeTo date out of range')
		return TemporalPlainDateParts{}
	}
	if parts.has_instant {
		if !temporal_relative_to_instant_in_range(parts) {
			runtime.throw_js_error('RangeError',
				'Temporal.Duration.compare relativeTo instant out of range')
			return TemporalPlainDateParts{}
		}
		return parts.date
	}
	if !temporal_plain_date_in_range(parts.date) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare relativeTo date out of range')
		return TemporalPlainDateParts{}
	}
	return parts.date
}

fn parse_temporal_relative_to_string(text string) ?TemporalRelativeToStringParts {
	return parse_temporal_relative_to_string_with_offset_validation(text, true)
}

fn parse_temporal_relative_to_string_with_offset_validation(text string, reject_offset_mismatch bool) ?TemporalRelativeToStringParts {
	time_separator := temporal_relative_to_date_time_separator_index(text)
	if time_separator < 0 {
		date_text := temporal_plain_date_strip_date_annotation(text) or { return none }
		date := parse_temporal_plain_date_only(date_text) or { return none }
		return TemporalRelativeToStringParts{
			date: date
		}
	}
	date := parse_temporal_plain_date_only(text[..time_separator]) or { return none }
	time := parse_temporal_relative_to_time(text[time_separator + 1..], reject_offset_mismatch) or {
		return none
	}
	return TemporalRelativeToStringParts{
		date:           date
		hour:           time.hour
		minute:         time.minute
		second:         time.second
		nanosecond:     time.nanosecond
		offset_minutes: time.offset_minutes
		has_instant:    time.has_instant
	}
}

fn parse_temporal_zoned_date_time_string_parts(text string, offset_mode string) ?TemporalRelativeToStringParts {
	return parse_temporal_relative_to_string_with_offset_validation(text, offset_mode == 'reject')
}

fn temporal_relative_to_date_time_separator_index(text string) int {
	for index, ch in text.bytes() {
		if ch == `[` {
			return -1
		}
		if ch == `T` || ch == `t` || ch == ` ` {
			return index
		}
	}
	return -1
}

struct TemporalRelativeToTimeParts {
	hour           int
	minute         int
	second         int
	nanosecond     int
	offset_minutes int
	has_instant    bool
}

fn parse_temporal_relative_to_time(text string, reject_offset_mismatch bool) ?TemporalRelativeToTimeParts {
	if text.len < 2 || !temporal_two_digit_range(text, 0, 23) {
		return none
	}
	mut index := 2
	mut minute := 0
	mut second := 0
	mut nanosecond := 0
	if index < text.len && text[index] == `:` {
		index++
		if !temporal_two_digit_range(text, index, 59) {
			return none
		}
		minute = temporal_two_digit_value(text, index)
		index += 2
		if index < text.len && text[index] == `:` {
			index++
			if !temporal_second_range(text, index) {
				return none
			}
			second = temporal_second_value(text, index)
			index += 2
			if index < text.len && temporal_fraction_separator(text[index]) {
				nanosecond = temporal_fractional_nanoseconds(text, index) or { return none }
				index = temporal_fractional_end(text, index)
			}
		} else if index < text.len && temporal_fraction_separator(text[index]) {
			return none
		}
	} else if index + 2 <= text.len && is_digit_byte(text[index]) {
		if !temporal_two_digit_range(text, index, 59) {
			return none
		}
		minute = temporal_two_digit_value(text, index)
		index += 2
		if index + 2 <= text.len && is_digit_byte(text[index]) {
			if !temporal_second_range(text, index) {
				return none
			}
			second = temporal_second_value(text, index)
			index += 2
			if index < text.len && temporal_fraction_separator(text[index]) {
				nanosecond = temporal_fractional_nanoseconds(text, index) or { return none }
				index = temporal_fractional_end(text, index)
			}
		} else if index < text.len && temporal_fraction_separator(text[index]) {
			return none
		}
	} else if index < text.len && temporal_fraction_separator(text[index]) {
		return none
	}
	suffix := text[index..]
	zone := parse_temporal_relative_to_zone_suffix(suffix, reject_offset_mismatch) or {
		return none
	}
	return TemporalRelativeToTimeParts{
		hour:           temporal_two_digit_value(text, 0)
		minute:         minute
		second:         second
		nanosecond:     nanosecond
		offset_minutes: zone.offset_minutes
		has_instant:    zone.has_instant
	}
}

struct TemporalRelativeToZoneSuffix {
	offset_minutes int
	has_instant    bool
}

fn parse_temporal_relative_to_zone_suffix(text string, reject_offset_mismatch bool) ?TemporalRelativeToZoneSuffix {
	if text == '' {
		return TemporalRelativeToZoneSuffix{}
	}
	if text[0] == `Z` || text[0] == `z` {
		if !temporal_time_zone_annotation_valid(text[1..]) {
			return none
		}
		return TemporalRelativeToZoneSuffix{
			has_instant: true
		}
	}
	if text[0] == `+` || text[0] == `-` {
		bracket_index := text.index('[') or { -1 }
		offset := if bracket_index >= 0 { text[..bracket_index] } else { text }
		offset_minutes := temporal_utc_offset_whole_minute_total(offset) or { return none }
		if bracket_index >= 0 {
			annotation := text[bracket_index..]
			if !temporal_time_zone_annotation_valid(annotation) {
				return none
			}
			if reject_offset_mismatch && !temporal_utc_offset_matches_annotation(offset, annotation) {
				return none
			}
		}
		return TemporalRelativeToZoneSuffix{
			offset_minutes: offset_minutes
			has_instant:    true
		}
	}
	if text[0] == `[` && temporal_time_zone_annotation_valid(text) {
		return TemporalRelativeToZoneSuffix{}
	}
	return none
}

fn temporal_second_range(text string, index int) bool {
	return temporal_two_digit_range(text, index, 60)
}

fn temporal_second_value(text string, index int) int {
	value := temporal_two_digit_value(text, index)
	return if value == 60 { 59 } else { value }
}

fn temporal_fractional_nanoseconds(text string, dot_index int) ?int {
	if dot_index + 1 >= text.len {
		return none
	}
	mut value := 0
	mut digits := 0
	for index in dot_index + 1 .. text.len {
		if !is_digit_byte(text[index]) {
			break
		}
		value = value * 10 + int(text[index]) - int(`0`)
		digits++
	}
	if digits == 0 || digits > 9 {
		return none
	}
	for digits < 9 {
		value *= 10
		digits++
	}
	return value
}

fn temporal_fractional_end(text string, dot_index int) int {
	mut index := dot_index + 1
	for index < text.len && is_digit_byte(text[index]) {
		index++
	}
	return index
}

fn temporal_relative_to_instant_in_range(parts TemporalRelativeToStringParts) bool {
	seconds := temporal_relative_to_epoch_second(parts)
	min_seconds := temporal_instant_boundary_second(temporal_instant_min_year,
		temporal_instant_min_month, temporal_instant_min_day)
	max_seconds := temporal_instant_boundary_second(temporal_instant_max_year,
		temporal_instant_max_month, temporal_instant_max_day)
	if seconds < min_seconds || seconds > max_seconds {
		return false
	}
	if seconds == min_seconds && parts.offset_minutes < 0 {
		return false
	}
	if seconds == max_seconds && parts.nanosecond > 0 {
		return false
	}
	return true
}

fn temporal_relative_to_epoch_second(parts TemporalRelativeToStringParts) i64 {
	day := i64(temporal_plain_date_epoch_day(parts.date))
	local := day * temporal_seconds_per_day + i64(parts.hour) * 3600 + i64(parts.minute) * 60 +
		i64(parts.second)
	return local - i64(parts.offset_minutes) * 60
}

fn temporal_instant_boundary_second(year int, month int, day int) i64 {
	date := TemporalPlainDateParts{
		year:  year
		month: month
		day:   day
	}
	return i64(temporal_plain_date_epoch_day(date)) * temporal_seconds_per_day
}
