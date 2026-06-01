module veloscript_core

import math

fn temporal_duration_round_calendar_unit_parts(parts TemporalDurationParts, options TemporalDurationRoundOptions) ?TemporalDurationParts {
	if !options.has_relative_to || options.smallest_unit !in ['year', 'month'] {
		return none
	}
	if options.largest_unit !in ['year', 'month'] {
		return none
	}
	rounded_units := temporal_duration_round_f64_to_increment(temporal_duration_total_calendar_unit(parts,
		options.relative_to_date, options.smallest_unit), options.rounding_increment,
		options.rounding_mode)
	if options.smallest_unit == 'year' {
		return TemporalDurationParts{
			years: f64(rounded_units)
		}
	}
	return temporal_duration_round_month_units_to_parts(rounded_units, options.largest_unit)
}

fn temporal_duration_round_calendar_week_parts(parts TemporalDurationParts, options TemporalDurationRoundOptions) ?TemporalDurationParts {
	if !options.has_relative_to || options.smallest_unit != 'week'
		|| options.largest_unit !in ['year', 'month'] {
		return none
	}
	target := temporal_duration_date_target(options.relative_to_date, parts)
	mut base := options.relative_to_date
	mut numbers := []f64{len: temporal_duration_fields.len, init: 0}
	if options.largest_unit == 'year' {
		years := temporal_calendar_whole_units_between(base, target, 'year')
		numbers[0] = f64(years)
		base = temporal_plain_date_add_calendar_units(base, 'year', years)
	}
	months := temporal_calendar_whole_units_between(base, target, 'month')
	numbers[1] = f64(months)
	base = temporal_plain_date_add_calendar_units(base, 'month', months)
	days := temporal_plain_date_epoch_day(target) - temporal_plain_date_epoch_day(base)
	clock_days := temporal_signed_decimal_ratio_to_f64(temporal_duration_signed_clock_nanoseconds(parts),
		temporal_duration_ns_per_day)
	numbers[2] = f64(temporal_duration_round_f64_to_increment((f64(days) + clock_days) / 7.0,
		options.rounding_increment, options.rounding_mode))
	for index, value in numbers {
		numbers[index] = canonical_temporal_duration_number(value)
	}
	return temporal_duration_parts_from_numbers(numbers)
}

fn temporal_duration_round_calendar_parts_from_total(total TemporalSignedDecimal, options TemporalDurationRoundOptions) TemporalDurationParts {
	day_text, remainder := temporal_decimal_div_mod_i64(total.digits, temporal_duration_ns_per_day)
	signed_days := int(bigint_decimal_integer_to_f64(day_text)) * total.sign
	target := temporal_plain_date_add_days(options.relative_to_date, signed_days)
	mut base := options.relative_to_date
	mut numbers := []f64{len: temporal_duration_fields.len, init: 0}
	if options.largest_unit == 'year' {
		years := temporal_calendar_whole_units_between(base, target, 'year')
		numbers[0] = f64(years)
		base = temporal_plain_date_add_calendar_units(base, 'year', years)
	}
	months := temporal_calendar_whole_units_between(base, target, 'month')
	numbers[1] = f64(months)
	base = temporal_plain_date_add_calendar_units(base, 'month', months)
	remaining_days := temporal_plain_date_epoch_day(target) - temporal_plain_date_epoch_day(base)
	if options.smallest_unit == 'week' {
		numbers[2] = f64(temporal_duration_round_calendar_remainder_weeks(remaining_days,
			remainder, total.sign, options))
	} else {
		numbers[3] = f64(remaining_days)
		temporal_duration_fill_lower_time_units(mut numbers, remainder, 'day')
		if total.sign < 0 {
			for index in 4 .. numbers.len {
				numbers[index] = -numbers[index]
			}
		}
	}
	for index, value in numbers {
		numbers[index] = canonical_temporal_duration_number(value)
	}
	return temporal_duration_parts_from_numbers(numbers)
}

fn temporal_duration_round_calendar_remainder_weeks(days int, remainder i64, sign int, options TemporalDurationRoundOptions) int {
	fractional_days := f64(remainder) * f64(sign) / f64(temporal_duration_ns_per_day)
	return temporal_duration_round_f64_to_increment((f64(days) + fractional_days) / 7.0,
		options.rounding_increment, options.rounding_mode)
}

fn temporal_duration_round_month_units_to_parts(months int, largest string) TemporalDurationParts {
	if largest == 'month' {
		return TemporalDurationParts{
			months: f64(months)
		}
	}
	sign := if months < 0 { -1 } else { 1 }
	abs_months := if months < 0 { -months } else { months }
	return TemporalDurationParts{
		years:  f64((abs_months / 12) * sign)
		months: f64((abs_months % 12) * sign)
	}
}

fn temporal_duration_round_f64_to_increment(value f64, increment i64, rounding_mode string) int {
	if value == 0 {
		return 0
	}
	sign := if value < 0 { -1 } else { 1 }
	step := if increment < 1 { i64(1) } else { increment }
	scaled := temporal_abs(value) / f64(step)
	lower := int(math.floor(scaled))
	fraction := scaled - f64(lower)
	mut magnitude := lower
	if temporal_duration_round_f64_fraction_up(lower, fraction, rounding_mode, sign) {
		magnitude++
	}
	return magnitude * int(step) * sign
}

fn temporal_duration_round_f64_fraction_up(lower int, fraction f64, rounding_mode string, sign int) bool {
	if fraction == 0 {
		return false
	}
	half_cmp := temporal_duration_round_f64_half_cmp(fraction)
	return match rounding_mode {
		'ceil' { sign > 0 }
		'floor' { sign < 0 }
		'expand' { true }
		'halfCeil' { half_cmp > 0 || (half_cmp == 0 && sign > 0) }
		'halfFloor' { half_cmp > 0 || (half_cmp == 0 && sign < 0) }
		'halfExpand' { half_cmp >= 0 }
		'halfTrunc' { half_cmp > 0 }
		'halfEven' { half_cmp > 0 || (half_cmp == 0 && lower % 2 == 1) }
		else { false }
	}
}

fn temporal_duration_round_f64_half_cmp(fraction f64) int {
	epsilon := 0.000000000001
	if fraction < 0.5 - epsilon {
		return -1
	}
	if fraction > 0.5 + epsilon {
		return 1
	}
	return 0
}
