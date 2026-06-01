module veloscript_core

struct TemporalInstantParsedTime {
	hour               int
	minute             int
	second             int
	nanosecond         int
	offset_nanoseconds string
}

struct TemporalInstantOffsetParse {
	nanoseconds string
	end_index   int
}

fn (mut runtime Runtime) temporal_instant_compare_values(args []Value) !Value {
	left := if args.len > 0 { args[0] } else { undefined_value() }
	right := if args.len > 1 { args[1] } else { undefined_value() }
	left_epoch := runtime.temporal_instant_epoch_nanoseconds_from_value(left)!
	if runtime.throwing {
		return undefined_value()
	}
	right_epoch := runtime.temporal_instant_epoch_nanoseconds_from_value(right)!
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

fn (mut runtime Runtime) temporal_instant_from_values(args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	epoch := runtime.temporal_instant_epoch_nanoseconds_from_value(value)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_instant_object_from_epoch_text(epoch)
}

fn (mut runtime Runtime) temporal_instant_from_epoch_milliseconds_values(args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	milliseconds := runtime.to_number_value(value)!
	if runtime.throwing {
		return undefined_value()
	}
	if !is_finite_number(milliseconds) || !is_integer_number(milliseconds) {
		runtime.throw_js_error('RangeError', 'Temporal.Instant.fromEpochMilliseconds invalid epoch')
		return undefined_value()
	}
	epoch := bigint_decimal_mul_text(i64(milliseconds).str(), '1000000')
	return runtime.temporal_instant_object_from_epoch_text(epoch)
}

fn (mut runtime Runtime) temporal_instant_from_epoch_nanoseconds_values(args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	epoch := runtime.to_bigint_value(value)!
	if runtime.throwing {
		return undefined_value()
	}
	return runtime.temporal_instant_object_from_epoch_text(epoch.text)
}

fn (mut runtime Runtime) temporal_instant_object_from_epoch_text(epoch string) Value {
	if !bigint_decimal_integer_abs_lte(epoch, temporal_instant_limit_nanoseconds_text) {
		runtime.throw_js_error('RangeError', 'Temporal.Instant epochNanoseconds out of range')
		return undefined_value()
	}
	return runtime.temporal_instant_object(bigint_value(epoch),
		runtime.current_temporal_instant_prototype())
}

fn (mut runtime Runtime) temporal_instant_epoch_nanoseconds_from_value(value Value) !string {
	if epoch := temporal_instant_epoch_nanoseconds(value) {
		return epoch.text
	}
	if value.kind == .object && value.text == temporal_zoned_date_time_name {
		epoch := value.hidden['epochNanoseconds'] or {
			runtime.throw_type_error('Temporal.ZonedDateTime epochNanoseconds missing')
			return ''
		}
		if epoch.kind != .bigint {
			runtime.throw_type_error('Temporal.ZonedDateTime epochNanoseconds invalid')
			return ''
		}
		return epoch.text
	}
	if value.kind == .str {
		return runtime.temporal_instant_epoch_nanoseconds_from_string(value.text)!
	}
	if value.kind in [.object, .func, .native_func] {
		text := runtime.to_js_string_value(value)!
		if runtime.throwing {
			return ''
		}
		return runtime.temporal_instant_epoch_nanoseconds_from_string(text)!
	}
	runtime.throw_type_error('Temporal.Instant.compare value must be a Temporal.Instant or string')
	return ''
}

fn (mut runtime Runtime) temporal_instant_epoch_nanoseconds_from_string(text string) !string {
	epoch := temporal_instant_parse_epoch_nanoseconds(text) or {
		runtime.throw_js_error('RangeError', 'invalid Temporal.Instant string')
		return ''
	}
	_ := runtime.temporal_instant_object_from_epoch_text(epoch)
	if runtime.throwing {
		return ''
	}
	return epoch
}

fn temporal_instant_parse_epoch_nanoseconds(text string) ?string {
	separator := temporal_instant_date_time_separator_index(text)
	if separator < 0 {
		return none
	}
	date := temporal_instant_parse_date(text[..separator]) or { return none }
	if !temporal_plain_date_parts_valid(date) {
		return none
	}
	time := temporal_instant_parse_time(text[separator + 1..]) or { return none }
	unix_day := temporal_plain_date_epoch_day(date) - temporal_plain_date_epoch_day(TemporalPlainDateParts{
		year:  1970
		month: 1
		day:   1
	})
	day_seconds := i64(unix_day) * temporal_seconds_per_day
	local_seconds := day_seconds + i64(time.hour) * 3600 + i64(time.minute) * 60 + i64(time.second)
	local_nanoseconds := bigint_decimal_add_text(bigint_decimal_mul_text(local_seconds.str(),
		'1000000000'), time.nanosecond.str())
	return bigint_decimal_sub_text(local_nanoseconds, time.offset_nanoseconds)
}

fn temporal_instant_parse_date(text string) ?TemporalPlainDateParts {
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
	return parse_temporal_plain_date_only(text)
}

fn temporal_instant_date_time_separator_index(text string) int {
	for index, ch in text.bytes() {
		if ch == `T` || ch == `t` || ch == ` ` {
			return index
		}
	}
	return -1
}

fn temporal_instant_parse_time(text string) ?TemporalInstantParsedTime {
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
	offset := temporal_instant_parse_zone_suffix(text[index..]) or { return none }
	return TemporalInstantParsedTime{
		hour:               temporal_two_digit_value(text, 0)
		minute:             minute
		second:             second
		nanosecond:         nanosecond
		offset_nanoseconds: offset.nanoseconds
	}
}

fn temporal_instant_parse_zone_suffix(text string) ?TemporalInstantOffsetParse {
	if text == '' {
		return none
	}
	if text[0] == `Z` || text[0] == `z` {
		if !temporal_instant_annotation_tail_valid(text[1..]) {
			return none
		}
		return TemporalInstantOffsetParse{
			nanoseconds: '0'
			end_index:   text.len
		}
	}
	if text[0] != `+` && text[0] != `-` {
		return none
	}
	offset := temporal_instant_parse_offset(text) or { return none }
	if !temporal_instant_annotation_tail_valid(text[offset.end_index..]) {
		return none
	}
	return offset
}

fn temporal_instant_parse_offset(text string) ?TemporalInstantOffsetParse {
	if text.len < 3 || (text[0] != `+` && text[0] != `-`) || !temporal_two_digit_range(text, 1, 23) {
		return none
	}
	mut index := 3
	hour := temporal_two_digit_value(text, 1)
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
			if !temporal_two_digit_range(text, index, 59) {
				return none
			}
			second = temporal_two_digit_value(text, index)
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
			if !temporal_two_digit_range(text, index, 59) {
				return none
			}
			second = temporal_two_digit_value(text, index)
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
	if index < text.len && text[index] != `[` {
		return none
	}
	total_seconds := i64(hour) * 3600 + i64(minute) * 60 + i64(second)
	total := bigint_decimal_add_text(bigint_decimal_mul_text(total_seconds.str(), '1000000000'),
		nanosecond.str())
	nanoseconds := if text[0] == `-` { bigint_decimal_sub_text('0', total) } else { total }
	return TemporalInstantOffsetParse{
		nanoseconds: nanoseconds
		end_index:   index
	}
}

fn temporal_fraction_separator(ch u8) bool {
	return ch == `.` || ch == `,`
}

fn temporal_instant_annotation_tail_valid(text string) bool {
	mut index := 0
	mut time_zone_count := 0
	mut calendar_count := 0
	mut critical_calendar := false
	for index < text.len {
		if text[index] != `[` {
			return false
		}
		relative_end := text[index..].index(']') or { return false }
		if relative_end <= 1 {
			return false
		}
		raw := text[index + 1..index + relative_end]
		mut content := raw
		critical := raw[0] == `!`
		if critical {
			if raw.len == 1 {
				return false
			}
			content = raw[1..]
		}
		equals := content.index('=') or { -1 }
		if equals >= 0 {
			key := content[..equals]
			if key == '' || equals == content.len - 1 || !temporal_annotation_key_valid(key) {
				return false
			}
			if key == 'u-ca' {
				calendar_count++
				critical_calendar = critical_calendar || critical
			} else if critical {
				return false
			}
		} else {
			if !temporal_instant_annotation_time_zone_valid(content) {
				return false
			}
			time_zone_count++
			if time_zone_count > 1 {
				return false
			}
		}
		index += relative_end + 1
	}
	return !(calendar_count > 1 && critical_calendar)
}

fn temporal_instant_annotation_time_zone_valid(text string) bool {
	if text.len == 0 || (text[0] != `+` && text[0] != `-`) {
		return true
	}
	if text.len < 3 || !temporal_two_digit_range(text, 1, 23) {
		return false
	}
	mut index := 3
	if index == text.len {
		return true
	}
	if text[index] == `:` {
		index++
		if !temporal_two_digit_range(text, index, 59) {
			return false
		}
		return index + 2 == text.len
	}
	if is_digit_byte(text[index]) {
		if !temporal_two_digit_range(text, index, 59) {
			return false
		}
		return index + 2 == text.len
	}
	return false
}

fn temporal_annotation_key_valid(key string) bool {
	for ch in key.bytes() {
		if ch >= `A` && ch <= `Z` {
			return false
		}
	}
	return true
}
