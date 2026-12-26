module vjs_core

import math
import strings

const temporal_duration_ns_per_second = i64(1000000000)
const temporal_duration_ns_per_minute = i64(60000000000)
const temporal_duration_ns_per_hour = i64(3600000000000)
const temporal_duration_ns_per_day = i64(86400000000000)
const temporal_duration_ns_per_second_text = '1000000000'
const temporal_duration_ns_per_minute_text = '60000000000'
const temporal_duration_ns_per_hour_text = '3600000000000'
const temporal_duration_ns_per_day_text = '86400000000000'
const temporal_duration_max_total_nanoseconds_text = '9007199254740991999999999'

struct TemporalDurationDisplayTime {
	days                 string
	hours                string
	minutes              string
	seconds              string
	fraction_nanoseconds i64
}

fn (mut runtime Runtime) temporal_duration_to_string_value(parts TemporalDurationParts, args []Value) !Value {
	options := runtime.temporal_duration_to_string_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	text := runtime.temporal_duration_to_string_text(parts, options)!
	if runtime.throwing {
		return undefined_value()
	}
	return string_value(text)
}

fn (mut runtime Runtime) temporal_duration_to_string_text(parts TemporalDurationParts, options TemporalDurationStringOptions) !string {
	sign := temporal_duration_sign(parts)
	rounded_total := temporal_duration_round_total_nanoseconds(temporal_duration_time_total_nanoseconds(parts),
		options.increment, options.rounding_mode, sign)
	if temporal_decimal_compare_text(rounded_total, temporal_duration_max_total_nanoseconds_text) > 0 {
		runtime.throw_js_error('RangeError', 'Temporal.Duration rounded value is out of range')
		return ''
	}
	time := temporal_duration_display_time(parts, rounded_total)
	negative := sign < 0 && temporal_duration_display_has_value(parts, time)
	mut out := strings.new_builder(64)
	if negative {
		out.write_string('-P')
	} else {
		out.write_u8(`P`)
	}
	mut has_date := false
	if temporal_duration_write_text_part(mut out, temporal_duration_abs_integer_text(parts.years),
		`Y`)
	{
		has_date = true
	}
	if temporal_duration_write_text_part(mut out, temporal_duration_abs_integer_text(parts.months),
		`M`)
	{
		has_date = true
	}
	if temporal_duration_write_text_part(mut out, temporal_duration_abs_integer_text(parts.weeks),
		`W`)
	{
		has_date = true
	}
	if temporal_duration_write_text_part(mut out, time.days, `D`) {
		has_date = true
	}
	time_text := temporal_duration_time_string(time, has_date, options)
	if time_text != '' {
		out.write_u8(`T`)
		out.write_string(time_text)
	}
	if !has_date && time_text == '' {
		return 'PT0S'
	}
	return out.str()
}

fn temporal_duration_write_text_part(mut out strings.Builder, text string, suffix u8) bool {
	if text == '0' {
		return false
	}
	out.write_string(text)
	out.write_u8(suffix)
	return true
}

fn temporal_duration_time_string(time TemporalDurationDisplayTime, has_date bool, options TemporalDurationStringOptions) string {
	mut out := strings.new_builder(32)
	if time.hours != '0' {
		out.write_string(time.hours)
		out.write_u8(`H`)
	}
	if time.minutes != '0' {
		out.write_string(time.minutes)
		out.write_u8(`M`)
	}
	if temporal_duration_should_include_seconds(time, has_date, options) {
		seconds := temporal_duration_seconds_string(time.seconds, time.fraction_nanoseconds,
			options)
		out.write_string(seconds)
		out.write_u8(`S`)
	}
	return out.str()
}

fn temporal_duration_should_include_seconds(time TemporalDurationDisplayTime, has_date bool, options TemporalDurationStringOptions) bool {
	if options.precision != temporal_duration_precision_auto {
		return true
	}
	if time.seconds != '0' || time.fraction_nanoseconds != 0 {
		return true
	}
	return !has_date && time.hours == '0' && time.minutes == '0'
}

fn temporal_duration_seconds_string(seconds string, fraction_nanoseconds i64, options TemporalDurationStringOptions) string {
	if options.precision == temporal_duration_precision_auto && fraction_nanoseconds == 0 {
		return seconds
	}
	if options.precision == 0 {
		return seconds
	}
	mut fraction := fraction_nanoseconds.str()
	for fraction.len < 9 {
		fraction = '0' + fraction
	}
	if options.precision == temporal_duration_precision_auto {
		for fraction.len > 0 && fraction.ends_with('0') {
			fraction = fraction[..fraction.len - 1]
		}
	} else {
		fraction = fraction[..options.precision]
	}
	if fraction == '' {
		return seconds
	}
	return seconds + '.' + fraction
}

fn temporal_duration_display_has_value(parts TemporalDurationParts, time TemporalDurationDisplayTime) bool {
	return parts.years != 0 || parts.months != 0 || parts.weeks != 0 || time.days != '0'
		|| time.hours != '0' || time.minutes != '0' || time.seconds != '0'
		|| time.fraction_nanoseconds != 0
}

fn temporal_duration_display_time(parts TemporalDurationParts, rounded_total_nanoseconds string) TemporalDurationDisplayTime {
	largest := temporal_duration_largest_balance_unit(parts)
	return match largest {
		'day' { temporal_duration_display_time_to_days(rounded_total_nanoseconds) }
		'hour' { temporal_duration_display_time_to_hours(rounded_total_nanoseconds) }
		'minute' { temporal_duration_display_time_to_minutes(rounded_total_nanoseconds) }
		else { temporal_duration_display_time_to_seconds(rounded_total_nanoseconds) }
	}
}

fn temporal_duration_largest_balance_unit(parts TemporalDurationParts) string {
	if parts.years != 0 || parts.months != 0 || parts.weeks != 0 || parts.days != 0 {
		return 'day'
	}
	if parts.hours != 0 {
		return 'hour'
	}
	if parts.minutes != 0 {
		return 'minute'
	}
	return 'second'
}

fn temporal_duration_display_time_to_days(total_nanoseconds string) TemporalDurationDisplayTime {
	days, day_remainder := temporal_decimal_div_mod_i64(total_nanoseconds,
		temporal_duration_ns_per_day)
	hours := day_remainder / temporal_duration_ns_per_hour
	hour_remainder := day_remainder % temporal_duration_ns_per_hour
	minutes := hour_remainder / temporal_duration_ns_per_minute
	minute_remainder := hour_remainder % temporal_duration_ns_per_minute
	seconds := minute_remainder / temporal_duration_ns_per_second
	fraction := minute_remainder % temporal_duration_ns_per_second
	return TemporalDurationDisplayTime{
		days:                 days
		hours:                hours.str()
		minutes:              minutes.str()
		seconds:              seconds.str()
		fraction_nanoseconds: fraction
	}
}

fn temporal_duration_display_time_to_hours(total_nanoseconds string) TemporalDurationDisplayTime {
	hours, hour_remainder := temporal_decimal_div_mod_i64(total_nanoseconds,
		temporal_duration_ns_per_hour)
	minutes := hour_remainder / temporal_duration_ns_per_minute
	minute_remainder := hour_remainder % temporal_duration_ns_per_minute
	seconds := minute_remainder / temporal_duration_ns_per_second
	fraction := minute_remainder % temporal_duration_ns_per_second
	return TemporalDurationDisplayTime{
		days:                 '0'
		hours:                hours
		minutes:              minutes.str()
		seconds:              seconds.str()
		fraction_nanoseconds: fraction
	}
}

fn temporal_duration_display_time_to_minutes(total_nanoseconds string) TemporalDurationDisplayTime {
	minutes, minute_remainder := temporal_decimal_div_mod_i64(total_nanoseconds,
		temporal_duration_ns_per_minute)
	seconds := minute_remainder / temporal_duration_ns_per_second
	fraction := minute_remainder % temporal_duration_ns_per_second
	return TemporalDurationDisplayTime{
		days:                 '0'
		hours:                '0'
		minutes:              minutes
		seconds:              seconds.str()
		fraction_nanoseconds: fraction
	}
}

fn temporal_duration_display_time_to_seconds(total_nanoseconds string) TemporalDurationDisplayTime {
	seconds, fraction := temporal_decimal_div_mod_i64(total_nanoseconds,
		temporal_duration_ns_per_second)
	return TemporalDurationDisplayTime{
		days:                 '0'
		hours:                '0'
		minutes:              '0'
		seconds:              seconds
		fraction_nanoseconds: fraction
	}
}

fn temporal_duration_round_total_nanoseconds(total_nanoseconds string, increment i64, rounding_mode string, sign int) string {
	if increment <= 1 {
		return total_nanoseconds
	}
	quotient, remainder := temporal_decimal_div_mod_i64(total_nanoseconds, increment)
	if remainder == 0 {
		return total_nanoseconds
	}
	mut rounded := bigint_decimal_mul_text(quotient, increment.str())
	if temporal_duration_rounds_up(quotient, remainder, increment, rounding_mode, sign) {
		rounded = bigint_decimal_add_text(rounded, increment.str())
	}
	return rounded
}

fn temporal_duration_rounds_up(quotient string, remainder i64, increment i64, rounding_mode string, sign int) bool {
	half_cmp := temporal_duration_compare_twice_remainder(remainder, increment)
	return match rounding_mode {
		'ceil' { sign > 0 }
		'floor' { sign < 0 }
		'expand' { true }
		'halfCeil' { half_cmp > 0 || (half_cmp == 0 && sign > 0) }
		'halfFloor' { half_cmp > 0 || (half_cmp == 0 && sign < 0) }
		'halfExpand' { half_cmp >= 0 }
		'halfTrunc' { half_cmp > 0 }
		'halfEven' { half_cmp > 0 || (half_cmp == 0 && temporal_decimal_text_is_odd(quotient)) }
		else { false }
	}
}

fn temporal_duration_compare_twice_remainder(remainder i64, increment i64) int {
	double_remainder := remainder * 2
	if double_remainder < increment {
		return -1
	}
	if double_remainder > increment {
		return 1
	}
	return 0
}

fn temporal_decimal_text_is_odd(text string) bool {
	clean := bigint_decimal_strip_leading_zeros(text)
	if clean == '0' {
		return false
	}
	return ((clean[clean.len - 1] - `0`) % 2) == 1
}

fn temporal_duration_time_total_nanoseconds(parts TemporalDurationParts) string {
	mut total := '0'
	total = temporal_decimal_add_scaled_integer(total, parts.days,
		temporal_duration_ns_per_day_text)
	total = temporal_decimal_add_scaled_integer(total, parts.hours,
		temporal_duration_ns_per_hour_text)
	total = temporal_decimal_add_scaled_integer(total, parts.minutes,
		temporal_duration_ns_per_minute_text)
	total = temporal_decimal_add_scaled_integer(total, parts.seconds,
		temporal_duration_ns_per_second_text)
	total = temporal_decimal_add_scaled_integer(total, parts.milliseconds, '1000000')
	total = temporal_decimal_add_scaled_integer(total, parts.microseconds, '1000')
	total = temporal_decimal_add_scaled_integer(total, parts.nanoseconds, '1')
	return total
}

fn temporal_decimal_compare_text(left string, right string) int {
	clean_left := bigint_decimal_strip_leading_zeros(left)
	clean_right := bigint_decimal_strip_leading_zeros(right)
	if clean_left.len < clean_right.len {
		return -1
	}
	if clean_left.len > clean_right.len {
		return 1
	}
	if clean_left < clean_right {
		return -1
	}
	if clean_left > clean_right {
		return 1
	}
	return 0
}

fn temporal_decimal_add_scaled_integer(total string, value f64, scale string) string {
	digits := temporal_duration_abs_integer_text(value)
	if digits == '0' {
		return total
	}
	return bigint_decimal_add_text(total, bigint_decimal_mul_text(digits, scale))
}

fn temporal_duration_abs_integer_text(value f64) string {
	if value == 0 {
		return '0'
	}
	return temporal_f64_integer_abs_text(temporal_abs(value))
}

fn temporal_f64_integer_abs_text(value f64) string {
	raw := math.f64_bits(value)
	exponent_bits := int((raw >> 52) & u64(0x7ff))
	fraction := raw & ((u64(1) << 52) - 1)
	mut mantissa := fraction
	mut exponent := -1022
	if exponent_bits != 0 {
		mantissa = (u64(1) << 52) | fraction
		exponent = exponent_bits - 1023
	}
	mut text := mantissa.str()
	shift := exponent - 52
	if shift >= 0 {
		for _ in 0 .. shift {
			text = bigint_decimal_mul_text(text, '2')
		}
	} else {
		for step := 0; step < -shift; step++ {
			text = temporal_decimal_divide_by_two(text)
		}
	}
	return bigint_decimal_strip_leading_zeros(text)
}

fn temporal_decimal_divide_by_two(text string) string {
	mut carry := 0
	mut out := []u8{cap: text.len}
	for index := 0; index < text.len; index++ {
		current := carry * 10 + int(text[index] - `0`)
		digit := current / 2
		carry = current % 2
		out << u8(digit + 48)
	}
	return bigint_decimal_strip_leading_zeros(out.bytestr())
}

fn temporal_decimal_div_mod_i64(text string, divisor i64) (string, i64) {
	mut remainder := i64(0)
	mut out := []u8{cap: text.len}
	for index := 0; index < text.len; index++ {
		current := remainder * 10 + i64(text[index] - `0`)
		digit := current / divisor
		remainder = current % divisor
		if out.len > 0 || digit != 0 {
			out << u8(digit + 48)
		}
	}
	if out.len == 0 {
		return '0', remainder
	}
	return out.bytestr(), remainder
}
