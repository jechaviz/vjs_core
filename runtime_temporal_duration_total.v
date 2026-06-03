module veloscript_core

import strings

struct TemporalDurationTotalOptions {
	unit             string
	relative_to      Value
	relative_to_date TemporalPlainDateParts
	has_relative_to  bool
}

fn (mut runtime Runtime) temporal_duration_total_computed_value(parts TemporalDurationParts, args []Value) !Value {
	options := runtime.temporal_duration_total_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.temporal_duration_validate_total_relative_to(options.relative_to,
		options.relative_to_date, options.unit, parts)!
	if runtime.throwing {
		return undefined_value()
	}
	if temporal_duration_total_unit_is_calendar(options.unit) {
		return runtime.temporal_duration_calendar_total_value(parts, options)!
	}
	return runtime.temporal_duration_fixed_total_value(parts, options)!
}

fn (mut runtime Runtime) temporal_duration_total_options(args []Value) !TemporalDurationTotalOptions {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .str {
		return TemporalDurationTotalOptions{
			unit: runtime.temporal_duration_total_unit(value)!
		}
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.Duration.prototype.total options must be an object or string')
		return TemporalDurationTotalOptions{}
	}
	relative_to := runtime.object_get_property_value(value, 'relativeTo')!
	if runtime.throwing {
		return TemporalDurationTotalOptions{}
	}
	mut relative_to_date := TemporalPlainDateParts{
		year:  1970
		month: 1
		day:   1
	}
	has_relative_to := relative_to.kind != .undefined
	if has_relative_to {
		relative_to_date = runtime.temporal_duration_relative_to_plain_date_parts(relative_to)!
		if runtime.throwing {
			return TemporalDurationTotalOptions{}
		}
	}
	unit_value := runtime.object_get_property_value(value, 'unit')!
	if runtime.throwing {
		return TemporalDurationTotalOptions{}
	}
	if unit_value.kind == .undefined {
		runtime.throw_js_error('RangeError', 'Temporal.Duration.prototype.total unit is required')
		return TemporalDurationTotalOptions{}
	}
	unit := runtime.temporal_duration_total_unit(unit_value)!
	if runtime.throwing {
		return TemporalDurationTotalOptions{}
	}
	return TemporalDurationTotalOptions{
		unit:             unit
		relative_to:      relative_to
		relative_to_date: relative_to_date
		has_relative_to:  has_relative_to
	}
}

fn (mut runtime Runtime) temporal_duration_total_unit(value Value) !string {
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	unit := temporal_duration_normalize_total_unit(text)
	if unit == '' {
		runtime.throw_js_error('RangeError', 'Temporal.Duration.prototype.total unit is invalid')
	}
	return unit
}

fn temporal_duration_normalize_total_unit(text string) string {
	return match text {
		'year', 'years' { 'year' }
		'month', 'months' { 'month' }
		'week', 'weeks' { 'week' }
		'day', 'days' { 'day' }
		'hour', 'hours' { 'hour' }
		'minute', 'minutes' { 'minute' }
		'second', 'seconds' { 'second' }
		'millisecond', 'milliseconds' { 'millisecond' }
		'microsecond', 'microseconds' { 'microsecond' }
		'nanosecond', 'nanoseconds' { 'nanosecond' }
		else { '' }
	}
}

fn temporal_duration_total_unit_is_calendar(unit string) bool {
	return temporal_calendar_total_unit_name(unit)
}

fn (mut runtime Runtime) temporal_duration_fixed_total_value(parts TemporalDurationParts, options TemporalDurationTotalOptions) !Value {
	if temporal_duration_has_calendar_units(parts) && !options.has_relative_to {
		return runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total relativeTo is required for calendar units')
	}
	total := temporal_duration_total_nanoseconds(parts, options.has_relative_to,
		options.relative_to_date)
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(temporal_signed_decimal_ratio_to_f64(total,
		temporal_duration_total_unit_nanoseconds(options.unit)))
}

fn (mut runtime Runtime) temporal_duration_calendar_total_value(parts TemporalDurationParts, options TemporalDurationTotalOptions) !Value {
	if !options.has_relative_to {
		return runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total relativeTo is required for calendar totals')
	}
	if temporal_duration_sign(parts) == 0 {
		return number_value(0)
	}
	runtime.temporal_duration_validate_zoned_total_target(parts, options.relative_to,
		options.relative_to_date)!
	if runtime.throwing {
		return undefined_value()
	}
	return match options.unit {
		'week' {
			total := temporal_duration_total_nanoseconds(parts, true, options.relative_to_date)
			if runtime.throwing {
				return undefined_value()
			}
			number_value(temporal_signed_decimal_ratio_to_f64(total,
				temporal_duration_ns_per_day * 7))
		}
		'month', 'year' {
			number_value(temporal_duration_total_calendar_unit(parts, options.relative_to_date,
				options.unit))
		}
		else {
			number_value(0)
		}
	}
}

fn (mut runtime Runtime) temporal_duration_validate_zoned_total_target(parts TemporalDurationParts, relative_to_value Value, relative_to TemporalPlainDateParts) ! {
	if relative_to_value.kind != .object || relative_to_value.text != temporal_zoned_date_time_name {
		return
	}
	epoch_nanoseconds := temporal_zoned_date_time_epoch_nanoseconds(relative_to_value) or { return }
	target := epoch_nanoseconds + temporal_duration_target_nanosecond_delta(parts, relative_to)
	if !is_finite_number(target) || temporal_abs(target) > temporal_instant_limit_nanoseconds {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.total target ZonedDateTime out of range')
		return
	}
}

fn temporal_duration_total_nanoseconds(parts TemporalDurationParts, has_relative_to bool, relative_to TemporalPlainDateParts) TemporalSignedDecimal {
	date_days := temporal_duration_total_date_days(parts, relative_to, has_relative_to)
	return temporal_signed_decimal_add(temporal_signed_decimal_days(date_days),
		temporal_duration_signed_clock_nanoseconds(parts))
}

fn temporal_duration_total_date_days(parts TemporalDurationParts, relative_to TemporalPlainDateParts, has_relative_to bool) f64 {
	if has_relative_to {
		target := temporal_duration_date_target(relative_to, parts)
		return f64(temporal_plain_date_epoch_day(target) - temporal_plain_date_epoch_day(relative_to))
	}
	return parts.days
}

fn temporal_duration_date_target(relative_to TemporalPlainDateParts, parts TemporalDurationParts) TemporalPlainDateParts {
	after_year_month := temporal_plain_date_add_year_month(relative_to, int(parts.years),
		int(parts.months))
	days := int(parts.weeks) * 7 + int(parts.days)
	return temporal_plain_date_add_days(after_year_month, days)
}

fn temporal_duration_signed_clock_nanoseconds(parts TemporalDurationParts) TemporalSignedDecimal {
	return TemporalSignedDecimal{
		sign:   temporal_duration_sign(parts)
		digits: temporal_duration_clock_total_nanoseconds(parts)
	}
}

fn temporal_duration_clock_total_nanoseconds(parts TemporalDurationParts) string {
	mut total := '0'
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

fn temporal_signed_decimal_days(days f64) TemporalSignedDecimal {
	sign := temporal_number_sign(days)
	if sign == 0 {
		return TemporalSignedDecimal{}
	}
	return TemporalSignedDecimal{
		sign:   sign
		digits: temporal_decimal_add_scaled_integer('0', days, temporal_duration_ns_per_day_text)
	}
}

fn temporal_number_sign(value f64) int {
	if value > 0 {
		return 1
	}
	if value < 0 {
		return -1
	}
	return 0
}

fn temporal_duration_total_unit_nanoseconds(unit string) i64 {
	return match unit {
		'day' { temporal_duration_ns_per_day }
		'hour' { temporal_duration_ns_per_hour }
		'minute' { temporal_duration_ns_per_minute }
		'second' { temporal_duration_ns_per_second }
		'millisecond' { i64(1000000) }
		'microsecond' { i64(1000) }
		else { i64(1) }
	}
}

fn temporal_signed_decimal_ratio_to_f64(total TemporalSignedDecimal, divisor i64) f64 {
	if total.sign == 0 || total.digits == '0' {
		return 0
	}
	quotient, remainder := temporal_decimal_div_mod_i64(total.digits, divisor)
	mut text := quotient
	if remainder != 0 {
		fraction := temporal_decimal_fraction_text(remainder, divisor, 34)
		mut out := strings.new_builder(quotient.len + 1 + fraction.len)
		out.write_string(quotient)
		out.write_u8(`.`)
		out.write_string(fraction)
		text = out.str()
	}
	mut number := text.f64()
	if total.sign < 0 {
		number = -number
	}
	return number
}

fn temporal_decimal_fraction_text(remainder i64, divisor i64, digits int) string {
	mut current := remainder
	mut out := []u8{cap: digits}
	for _ in 0 .. digits {
		current *= 10
		digit := current / divisor
		current %= divisor
		out << u8(digit + 48)
	}
	for out.len > 0 && out[out.len - 1] == `0` {
		out.delete_last()
	}
	return out.bytestr()
}

fn temporal_duration_total_calendar_unit(parts TemporalDurationParts, relative_to TemporalPlainDateParts, unit string) f64 {
	target := temporal_duration_date_target(relative_to, parts)
	count := temporal_calendar_whole_units_between(relative_to, target, unit)
	base := temporal_plain_date_add_calendar_units(relative_to, unit, count)
	clock_nanoseconds := temporal_duration_signed_clock_nanoseconds(parts)
	if count >= 0 {
		next := temporal_plain_date_add_calendar_units(relative_to, unit, count + 1)
		day_delta := temporal_plain_date_epoch_day(target) - temporal_plain_date_epoch_day(base)
		denominator_days := temporal_plain_date_epoch_day(next) - temporal_plain_date_epoch_day(base)
		return temporal_duration_calendar_total_decimal(count, day_delta, clock_nanoseconds,
			denominator_days)
	}
	previous := temporal_plain_date_add_calendar_units(relative_to, unit, count - 1)
	day_delta := temporal_plain_date_epoch_day(target) - temporal_plain_date_epoch_day(base)
	denominator_days := temporal_plain_date_epoch_day(base) - temporal_plain_date_epoch_day(previous)
	return temporal_duration_calendar_total_decimal(count, day_delta, clock_nanoseconds,
		denominator_days)
}

fn temporal_duration_calendar_total_decimal(count int, day_delta int, clock_nanoseconds TemporalSignedDecimal, denominator_days int) f64 {
	if denominator_days == 0 {
		return f64(count)
	}
	denominator := i64(denominator_days) * temporal_duration_ns_per_day
	fraction_numerator := temporal_signed_decimal_add(temporal_signed_decimal_scaled_integer(day_delta,
		temporal_duration_ns_per_day_text), clock_nanoseconds)
	total_numerator := temporal_signed_decimal_add(temporal_signed_decimal_scaled_integer(count,
		denominator.str()), fraction_numerator)
	return temporal_signed_decimal_ratio_to_f64(total_numerator, denominator)
}

fn temporal_signed_decimal_scaled_integer(value int, scale string) TemporalSignedDecimal {
	if value == 0 {
		return TemporalSignedDecimal{}
	}
	sign := if value < 0 { -1 } else { 1 }
	magnitude := if value < 0 { -value } else { value }
	return TemporalSignedDecimal{
		sign:   sign
		digits: bigint_decimal_mul_text(magnitude.str(), scale)
	}
}

fn temporal_calendar_whole_units_between(start TemporalPlainDateParts, target TemporalPlainDateParts, unit string) int {
	mut count := if unit == 'year' {
		target.year - start.year
	} else {
		(target.year - start.year) * 12 + (target.month - start.month)
	}
	mut candidate := temporal_plain_date_add_calendar_units(start, unit, count)
	if temporal_plain_date_compare(target, start) < 0 {
		for temporal_plain_date_compare(candidate, target) < 0 {
			count++
			candidate = temporal_plain_date_add_calendar_units(start, unit, count)
		}
		for {
			previous := temporal_plain_date_add_calendar_units(start, unit, count - 1)
			if temporal_plain_date_compare(previous, target) < 0 {
				return count
			}
			count--
		}
		return count
	}
	if temporal_plain_date_compare(candidate, target) > 0 {
		for temporal_plain_date_compare(candidate, target) > 0 {
			count--
			candidate = temporal_plain_date_add_calendar_units(start, unit, count)
		}
		return count
	}
	for {
		next := temporal_plain_date_add_calendar_units(start, unit, count + 1)
		if temporal_plain_date_compare(next, target) > 0 {
			return count
		}
		count++
	}
	return count
}

fn temporal_plain_date_add_calendar_units(date TemporalPlainDateParts, unit string, count int) TemporalPlainDateParts {
	return if unit == 'year' {
		temporal_plain_date_add_year_month(date, count, 0)
	} else {
		temporal_plain_date_add_year_month(date, 0, count)
	}
}
