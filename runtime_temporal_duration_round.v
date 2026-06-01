module veloscript_core

import math

struct TemporalDurationRoundOptions {
	largest_unit       string
	smallest_unit      string
	rounding_increment i64
	rounding_mode      string
	relative_to        Value
	relative_to_date   TemporalPlainDateParts
	has_relative_to    bool
}

fn (mut runtime Runtime) temporal_duration_round_value(parts TemporalDurationParts, args []Value) !Value {
	options := runtime.temporal_duration_round_options(parts, args)!
	if runtime.throwing {
		return undefined_value()
	}
	runtime.temporal_duration_validate_round_relative_to(parts, options)!
	if runtime.throwing {
		return undefined_value()
	}
	if temporal_duration_round_uses_zoned_time_remainder(parts, options) {
		result := temporal_duration_round_zoned_time_remainder_parts(parts, options)
		return runtime.temporal_duration_object(result,
			runtime.current_temporal_duration_prototype())
	}
	if calendar := temporal_duration_round_calendar_unit_parts(parts, options) {
		return runtime.temporal_duration_object(calendar,
			runtime.current_temporal_duration_prototype())
	}
	if exact := temporal_duration_round_exact_calendar_larger_parts(parts, options) {
		return runtime.temporal_duration_object(exact,
			runtime.current_temporal_duration_prototype())
	}
	total := temporal_duration_round_total(parts, options)
	rounded := temporal_duration_round_total_to_increment(total, options)
	if !temporal_duration_round_total_fits_components(rounded, options.largest_unit) {
		return runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round result is out of range')
	}
	result := temporal_duration_round_parts_from_total(rounded, options)
	if !temporal_duration_arithmetic_result_range_valid(result) {
		return runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round result is out of range')
	}
	return runtime.temporal_duration_object(result, runtime.current_temporal_duration_prototype())
}

fn (mut runtime Runtime) temporal_duration_validate_round_relative_to(parts TemporalDurationParts, options TemporalDurationRoundOptions) ! {
	if options.relative_to.kind != .object
		|| options.relative_to.text != temporal_zoned_date_time_name {
		return
	}
	if !temporal_duration_round_needs_zoned_day_boundary(options) {
		return
	}
	epoch := options.relative_to.hidden['epochNanoseconds'] or { return }
	if epoch.kind != .bigint {
		return
	}
	limit := bigint_decimal_sub_text(temporal_instant_limit_nanoseconds_text(),
		temporal_duration_ns_per_day_text)
	if bigint_decimal_compare_text(epoch.text, limit) > 0 {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round relativeTo ZonedDateTime out of range')
		return
	}
	if temporal_duration_sign(parts) == 0 {
		return
	}
	target := bigint_decimal_add_text(epoch.text, temporal_duration_round_target_delta_text(parts,
		options.relative_to_date))
	if bigint_decimal_compare_text(target, temporal_instant_limit_nanoseconds_text()) > 0
		|| bigint_decimal_compare_text(target, '-' + temporal_instant_limit_nanoseconds_text()) < 0 {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round target ZonedDateTime out of range')
	}
}

fn temporal_duration_round_needs_zoned_day_boundary(options TemporalDurationRoundOptions) bool {
	return options.largest_unit in ['year', 'month', 'week', 'day']
}

fn temporal_duration_round_target_delta_text(parts TemporalDurationParts, relative_to TemporalPlainDateParts) string {
	total := temporal_duration_total_nanoseconds(parts, true, relative_to)
	if total.sign == 0 {
		return '0'
	}
	return if total.sign < 0 { '-' + total.digits } else { total.digits }
}

fn (mut runtime Runtime) temporal_duration_round_options(parts TemporalDurationParts, args []Value) !TemporalDurationRoundOptions {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .str {
		smallest := runtime.temporal_duration_round_unit(value, 'smallestUnit')!
		if runtime.throwing {
			return TemporalDurationRoundOptions{}
		}
		return temporal_duration_round_options_default(parts, smallest)
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.Duration.prototype.round options must be an object or string')
		return TemporalDurationRoundOptions{}
	}
	largest_value := runtime.object_get_property_value(value, 'largestUnit')!
	if runtime.throwing {
		return TemporalDurationRoundOptions{}
	}
	mut largest := ''
	if largest_value.kind != .undefined {
		largest = runtime.temporal_duration_round_largest_unit(largest_value)!
		if runtime.throwing {
			return TemporalDurationRoundOptions{}
		}
	}
	relative_to := runtime.object_get_property_value(value, 'relativeTo')!
	if runtime.throwing {
		return TemporalDurationRoundOptions{}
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
			return TemporalDurationRoundOptions{}
		}
	}
	increment := runtime.temporal_duration_rounding_increment_option(value)!
	if runtime.throwing {
		return TemporalDurationRoundOptions{}
	}
	rounding_mode := runtime.temporal_duration_rounding_mode_option_default(value, 'halfExpand')!
	if runtime.throwing {
		return TemporalDurationRoundOptions{}
	}
	smallest_value := runtime.object_get_property_value(value, 'smallestUnit')!
	if runtime.throwing {
		return TemporalDurationRoundOptions{}
	}
	mut smallest := ''
	if smallest_value.kind != .undefined {
		smallest = runtime.temporal_duration_round_unit(smallest_value, 'smallestUnit')!
		if runtime.throwing {
			return TemporalDurationRoundOptions{}
		}
	}
	if largest == '' && smallest == '' {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round largestUnit or smallestUnit is required')
		return TemporalDurationRoundOptions{}
	}
	if largest == '' && smallest == 'week' && temporal_duration_has_calendar_units(parts) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round largestUnit is required when rounding calendar units to weeks')
		return TemporalDurationRoundOptions{}
	}
	if largest == '' || largest == 'auto' {
		largest = temporal_duration_default_round_largest_unit(parts, smallest)
	}
	if smallest != ''
		&& temporal_duration_round_unit_rank(largest) > temporal_duration_round_unit_rank(smallest) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round largestUnit must not be smaller than smallestUnit')
		return TemporalDurationRoundOptions{}
	}
	runtime.temporal_duration_validate_rounding_increment(smallest, increment)!
	if runtime.throwing {
		return TemporalDurationRoundOptions{}
	}
	if temporal_duration_round_requires_relative_to(parts, largest, smallest) && !has_relative_to {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round relativeTo is required for calendar units')
		return TemporalDurationRoundOptions{}
	}
	return TemporalDurationRoundOptions{
		largest_unit:       largest
		smallest_unit:      smallest
		rounding_increment: increment
		rounding_mode:      rounding_mode
		relative_to:        relative_to
		relative_to_date:   relative_to_date
		has_relative_to:    has_relative_to
	}
}

fn temporal_duration_round_uses_zoned_time_remainder(parts TemporalDurationParts, options TemporalDurationRoundOptions) bool {
	return options.relative_to.kind == .object
		&& options.relative_to.text == temporal_zoned_date_time_name && options.smallest_unit != ''
		&& temporal_duration_round_unit_rank(options.smallest_unit) > temporal_duration_round_unit_rank('day')
		&& temporal_duration_has_date_units(parts)
}

fn temporal_duration_round_zoned_time_remainder_parts(parts TemporalDurationParts, options TemporalDurationRoundOptions) TemporalDurationParts {
	clock := TemporalDurationParts{
		hours:        parts.hours
		minutes:      parts.minutes
		seconds:      parts.seconds
		milliseconds: parts.milliseconds
		microseconds: parts.microseconds
		nanoseconds:  parts.nanoseconds
	}
	rounded_clock := temporal_duration_round_total_to_increment(temporal_duration_signed_clock_nanoseconds(clock),
		options)
	clock_largest := temporal_duration_largest_existing_time_unit(clock)
	clock_parts := temporal_duration_parts_from_signed_total(rounded_clock, clock_largest)
	return TemporalDurationParts{
		years:        parts.years
		months:       parts.months
		weeks:        parts.weeks
		days:         parts.days
		hours:        clock_parts.hours
		minutes:      clock_parts.minutes
		seconds:      clock_parts.seconds
		milliseconds: clock_parts.milliseconds
		microseconds: clock_parts.microseconds
		nanoseconds:  clock_parts.nanoseconds
	}
}

fn temporal_duration_largest_existing_time_unit(parts TemporalDurationParts) string {
	if parts.hours != 0 {
		return 'hour'
	}
	if parts.minutes != 0 {
		return 'minute'
	}
	if parts.seconds != 0 {
		return 'second'
	}
	if parts.milliseconds != 0 {
		return 'millisecond'
	}
	if parts.microseconds != 0 {
		return 'microsecond'
	}
	return 'nanosecond'
}

fn temporal_duration_round_exact_calendar_larger_parts(parts TemporalDurationParts, options TemporalDurationRoundOptions) ?TemporalDurationParts {
	if !options.has_relative_to || options.largest_unit !in ['year', 'month']
		|| temporal_duration_has_time_remainder(parts) {
		return none
	}
	target := temporal_duration_date_target(options.relative_to_date, parts)
	mut numbers := []f64{len: temporal_duration_fields.len, init: 0}
	if options.largest_unit == 'year' {
		years := temporal_calendar_whole_units_between(options.relative_to_date, target, 'year')
		year_base := temporal_plain_date_add_calendar_units(options.relative_to_date, 'year', years)
		if temporal_plain_date_compare(year_base, target) == 0 {
			numbers[0] = f64(years)
			return temporal_duration_parts_from_numbers(numbers)
		}
	}
	months := temporal_calendar_whole_units_between(options.relative_to_date, target, 'month')
	month_base := temporal_plain_date_add_calendar_units(options.relative_to_date, 'month', months)
	if temporal_plain_date_compare(month_base, target) != 0 {
		return none
	}
	numbers[1] = f64(months)
	return temporal_duration_parts_from_numbers(numbers)
}

fn temporal_duration_has_time_remainder(parts TemporalDurationParts) bool {
	return parts.hours != 0 || parts.minutes != 0 || parts.seconds != 0 || parts.milliseconds != 0
		|| parts.microseconds != 0 || parts.nanoseconds != 0
}

fn temporal_duration_round_options_default(parts TemporalDurationParts, smallest string) TemporalDurationRoundOptions {
	return TemporalDurationRoundOptions{
		largest_unit:       temporal_duration_default_round_largest_unit(parts, smallest)
		smallest_unit:      smallest
		rounding_increment: 1
		rounding_mode:      'halfExpand'
		relative_to_date:   TemporalPlainDateParts{
			year:  1970
			month: 1
			day:   1
		}
	}
}

fn (mut runtime Runtime) temporal_duration_round_unit(value Value, name string) !string {
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	unit := temporal_duration_normalize_total_unit(text)
	if unit == '' {
		runtime.throw_js_error('RangeError', 'Temporal.Duration.prototype.round ${name} is invalid')
	}
	return unit
}

fn (mut runtime Runtime) temporal_duration_round_largest_unit(value Value) !string {
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	if text == 'auto' {
		return 'auto'
	}
	unit := temporal_duration_normalize_total_unit(text)
	if unit == '' {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round largestUnit is invalid')
	}
	return unit
}

fn (mut runtime Runtime) temporal_duration_rounding_increment_option(options Value) !i64 {
	value := runtime.object_get_property_value(options, 'roundingIncrement')!
	if runtime.throwing || value.kind == .undefined {
		return 1
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 1
	}
	if is_nan_number(number) || !is_finite_number(number) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round roundingIncrement is out of range')
		return 1
	}
	increment := math.trunc(number)
	if increment < 1 || increment > 1000000000 {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round roundingIncrement is out of range')
		return 1
	}
	return i64(increment)
}

fn (mut runtime Runtime) temporal_duration_validate_rounding_increment(smallest string, increment i64) ! {
	if smallest == '' || increment == 1 {
		return
	}
	group := match smallest {
		'hour' { i64(24) }
		'minute', 'second' { i64(60) }
		'millisecond', 'microsecond', 'nanosecond' { i64(1000) }
		else { i64(0) }
	}

	if group != 0 && (increment >= group || group % increment != 0) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.prototype.round roundingIncrement is invalid')
	}
}

fn temporal_duration_round_requires_relative_to(parts TemporalDurationParts, largest string, smallest string) bool {
	if temporal_duration_has_calendar_units(parts) {
		return true
	}
	return temporal_duration_round_unit_rank(largest) < temporal_duration_round_unit_rank('day')
		|| (smallest != ''
		&& temporal_duration_round_unit_rank(smallest) < temporal_duration_round_unit_rank('day'))
}

fn temporal_duration_default_round_largest_unit(parts TemporalDurationParts, smallest string) string {
	largest := temporal_duration_largest_existing_unit(parts)
	if smallest != ''
		&& temporal_duration_round_unit_rank(smallest) < temporal_duration_round_unit_rank(largest) {
		return smallest
	}
	return largest
}

fn temporal_duration_largest_existing_unit(parts TemporalDurationParts) string {
	if parts.years != 0 {
		return 'year'
	}
	if parts.months != 0 {
		return 'month'
	}
	if parts.weeks != 0 {
		return 'week'
	}
	if parts.days != 0 {
		return 'day'
	}
	if parts.hours != 0 {
		return 'hour'
	}
	if parts.minutes != 0 {
		return 'minute'
	}
	if parts.seconds != 0 {
		return 'second'
	}
	if parts.milliseconds != 0 {
		return 'millisecond'
	}
	if parts.microseconds != 0 {
		return 'microsecond'
	}
	return 'nanosecond'
}

fn temporal_duration_round_unit_rank(unit string) int {
	return match unit {
		'year' { 0 }
		'month' { 1 }
		'week' { 2 }
		'day' { 3 }
		'hour' { 4 }
		'minute' { 5 }
		'second' { 6 }
		'millisecond' { 7 }
		'microsecond' { 8 }
		else { 9 }
	}
}

fn temporal_duration_round_total(parts TemporalDurationParts, options TemporalDurationRoundOptions) TemporalSignedDecimal {
	if options.has_relative_to {
		return temporal_duration_total_nanoseconds(parts, true, options.relative_to_date)
	}
	date_days := parts.weeks * 7 + parts.days
	return temporal_signed_decimal_add(temporal_signed_decimal_days(date_days),
		temporal_duration_signed_clock_nanoseconds(parts))
}

fn temporal_duration_round_total_to_increment(total TemporalSignedDecimal, options TemporalDurationRoundOptions) TemporalSignedDecimal {
	if total.sign == 0 || total.digits == '0' || options.smallest_unit == '' {
		return total
	}
	unit_nanoseconds := temporal_duration_round_unit_nanoseconds_text(options.smallest_unit)
	quantum := bigint_decimal_mul_text(unit_nanoseconds, options.rounding_increment.str())
	rounded := temporal_duration_round_total_nanoseconds_decimal(total.digits, quantum,
		options.rounding_mode, total.sign)
	return TemporalSignedDecimal{
		sign:   total.sign
		digits: rounded
	}
}

fn temporal_duration_round_total_fits_components(total TemporalSignedDecimal, largest string) bool {
	if total.sign == 0 || total.digits == '0' {
		return true
	}
	component := match largest {
		'week' { temporal_duration_round_week_component(total.digits) }
		'day' { temporal_duration_round_div_component(total.digits, temporal_duration_ns_per_day) }
		'hour' { temporal_duration_round_div_component(total.digits, temporal_duration_ns_per_hour) }
		'minute' { temporal_duration_round_div_component(total.digits, temporal_duration_ns_per_minute) }
		'second' { temporal_duration_round_div_component(total.digits, temporal_duration_ns_per_second) }
		'millisecond' { temporal_duration_round_div_component(total.digits, 1000000) }
		'microsecond' { temporal_duration_round_div_component(total.digits, 1000) }
		'nanosecond' { total.digits }
		else { '0' }
	}
	return bigint_decimal_integer_fits_f64(component)
}

fn temporal_duration_round_div_component(total string, divisor i64) string {
	quotient, _ := temporal_decimal_div_mod_i64(total, divisor)
	return quotient
}

fn temporal_duration_round_week_component(total string) string {
	days := temporal_duration_round_div_component(total, temporal_duration_ns_per_day)
	weeks, _ := bigint_decimal_div_mod_text(days, '7') or { return days }
	return weeks
}

fn temporal_duration_round_total_nanoseconds_decimal(total_nanoseconds string, increment string, rounding_mode string, sign int) string {
	if temporal_decimal_compare_text(increment, '1') <= 0 {
		return total_nanoseconds
	}
	quotient, remainder := bigint_decimal_div_mod_text(total_nanoseconds, increment) or {
		return total_nanoseconds
	}
	if remainder == '0' {
		return total_nanoseconds
	}
	mut rounded := bigint_decimal_mul_text(quotient, increment)
	if temporal_duration_rounds_up_decimal(quotient, remainder, increment, rounding_mode, sign) {
		rounded = bigint_decimal_add_text(rounded, increment)
	}
	return rounded
}

fn temporal_duration_round_unit_nanoseconds_text(unit string) string {
	return match unit {
		'week' { bigint_decimal_mul_text(temporal_duration_ns_per_day_text, '7') }
		'day' { temporal_duration_ns_per_day_text }
		'hour' { temporal_duration_ns_per_hour_text }
		'minute' { temporal_duration_ns_per_minute_text }
		'second' { temporal_duration_ns_per_second_text }
		'millisecond' { '1000000' }
		'microsecond' { '1000' }
		else { '1' }
	}
}

fn temporal_duration_rounds_up_decimal(quotient string, remainder string, increment string, rounding_mode string, sign int) bool {
	half_cmp := temporal_decimal_compare_text(bigint_decimal_mul_text(remainder, '2'), increment)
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

fn temporal_duration_round_parts_from_total(total TemporalSignedDecimal, options TemporalDurationRoundOptions) TemporalDurationParts {
	if total.sign == 0 || total.digits == '0' {
		return TemporalDurationParts{}
	}
	if options.largest_unit in ['year', 'month'] {
		return temporal_duration_round_calendar_parts_from_total(total, options)
	}
	if options.largest_unit == 'week' {
		return temporal_duration_round_week_parts_from_total(total)
	}
	return temporal_duration_parts_from_signed_total(total, options.largest_unit)
}

fn temporal_duration_round_week_parts_from_total(total TemporalSignedDecimal) TemporalDurationParts {
	day_text, remainder := temporal_decimal_div_mod_i64(total.digits, temporal_duration_ns_per_day)
	weeks_text, days_remainder := bigint_decimal_div_mod_text(day_text, '7') or {
		return TemporalDurationParts{}
	}
	mut numbers := []f64{len: temporal_duration_fields.len, init: 0}
	numbers[2] = bigint_decimal_integer_to_f64(weeks_text)
	numbers[3] = bigint_decimal_integer_to_f64(days_remainder)
	temporal_duration_fill_lower_time_units(mut numbers, remainder, 'day')
	for index, value in numbers {
		numbers[index] = canonical_temporal_duration_number(value * f64(total.sign))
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
	numbers[3] = f64(temporal_plain_date_epoch_day(target) - temporal_plain_date_epoch_day(base))
	temporal_duration_fill_lower_time_units(mut numbers, remainder, 'day')
	for index, value in numbers {
		numbers[index] = canonical_temporal_duration_number(value)
	}
	return temporal_duration_parts_from_numbers(numbers)
}
