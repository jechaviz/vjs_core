module veloscript_core

struct TemporalSignedDecimal {
	sign   int
	digits string
}

fn (mut runtime Runtime) temporal_duration_binary_value(parts TemporalDurationParts, args []Value, operation string) !Value {
	other_value := if args.len > 0 { args[0] } else { undefined_value() }
	other := runtime.to_temporal_duration_parts(other_value)!
	if runtime.throwing {
		return undefined_value()
	}
	if temporal_duration_has_calendar_units(parts) || temporal_duration_has_calendar_units(other) {
		return runtime.throw_js_error('RangeError',
			'Temporal.Duration arithmetic with calendar units requires relativeTo')
	}
	right := if operation == 'subtract' {
		temporal_duration_negated_parts(other)
	} else {
		other
	}
	total := temporal_signed_decimal_add(temporal_duration_signed_total_nanoseconds(parts),
		temporal_duration_signed_total_nanoseconds(right))
	if temporal_decimal_compare_text(total.digits, temporal_duration_max_total_nanoseconds_text) > 0 {
		return runtime.throw_js_error('RangeError',
			'Temporal.Duration arithmetic result is out of range')
	}
	largest := temporal_duration_largest_arithmetic_unit(parts, right)
	result := temporal_duration_parts_from_signed_total(total, largest)
	if !temporal_duration_arithmetic_result_range_valid(result) {
		return runtime.throw_js_error('RangeError',
			'Temporal.Duration arithmetic result is out of range')
	}
	return runtime.temporal_duration_object(result, runtime.current_temporal_duration_prototype())
}

fn temporal_duration_signed_total_nanoseconds(parts TemporalDurationParts) TemporalSignedDecimal {
	return TemporalSignedDecimal{
		sign:   temporal_duration_sign(parts)
		digits: temporal_duration_time_total_nanoseconds(parts)
	}
}

fn temporal_signed_decimal_add(left TemporalSignedDecimal, right TemporalSignedDecimal) TemporalSignedDecimal {
	if left.sign == 0 {
		return right
	}
	if right.sign == 0 {
		return left
	}
	if left.sign == right.sign {
		return TemporalSignedDecimal{
			sign:   left.sign
			digits: bigint_decimal_add_text(left.digits, right.digits)
		}
	}
	comparison := temporal_decimal_compare_text(left.digits, right.digits)
	if comparison == 0 {
		return TemporalSignedDecimal{
			sign:   0
			digits: '0'
		}
	}
	if comparison > 0 {
		return TemporalSignedDecimal{
			sign:   left.sign
			digits: bigint_decimal_sub_text(left.digits, right.digits)
		}
	}
	return TemporalSignedDecimal{
		sign:   right.sign
		digits: bigint_decimal_sub_text(right.digits, left.digits)
	}
}

fn temporal_duration_arithmetic_result_range_valid(parts TemporalDurationParts) bool {
	if !temporal_duration_range_valid(parts) {
		return false
	}
	rounded_total := temporal_duration_time_total_nanoseconds(parts)
	return temporal_decimal_compare_text(rounded_total,
		temporal_duration_max_total_nanoseconds_text) <= 0
}

fn temporal_duration_largest_arithmetic_unit(left TemporalDurationParts, right TemporalDurationParts) string {
	if left.days != 0 || right.days != 0 {
		return 'day'
	}
	if left.hours != 0 || right.hours != 0 {
		return 'hour'
	}
	if left.minutes != 0 || right.minutes != 0 {
		return 'minute'
	}
	if left.seconds != 0 || right.seconds != 0 {
		return 'second'
	}
	if left.milliseconds != 0 || right.milliseconds != 0 {
		return 'millisecond'
	}
	if left.microseconds != 0 || right.microseconds != 0 {
		return 'microsecond'
	}
	return 'nanosecond'
}

fn temporal_duration_parts_from_signed_total(total TemporalSignedDecimal, largest string) TemporalDurationParts {
	if total.sign == 0 || total.digits == '0' {
		return TemporalDurationParts{}
	}
	numbers := temporal_duration_numbers_from_abs_total(total.digits, largest)
	mut signed := []f64{cap: temporal_duration_fields.len}
	for value in numbers {
		signed << canonical_temporal_duration_number(value * f64(total.sign))
	}
	return temporal_duration_parts_from_numbers(signed)
}

fn temporal_duration_numbers_from_abs_total(total string, largest string) []f64 {
	mut numbers := []f64{len: temporal_duration_fields.len, init: 0}
	mut remainder := i64(0)
	match largest {
		'day' {
			days, day_remainder := temporal_decimal_div_mod_i64(total, temporal_duration_ns_per_day)
			numbers[3] = bigint_decimal_integer_to_f64(days)
			remainder = day_remainder
		}
		'hour' {
			hours, hour_remainder := temporal_decimal_div_mod_i64(total,
				temporal_duration_ns_per_hour)
			numbers[4] = bigint_decimal_integer_to_f64(hours)
			remainder = hour_remainder
		}
		'minute' {
			minutes, minute_remainder := temporal_decimal_div_mod_i64(total,
				temporal_duration_ns_per_minute)
			numbers[5] = bigint_decimal_integer_to_f64(minutes)
			remainder = minute_remainder
		}
		'second' {
			seconds, second_remainder := temporal_decimal_div_mod_i64(total,
				temporal_duration_ns_per_second)
			numbers[6] = bigint_decimal_integer_to_f64(seconds)
			remainder = second_remainder
		}
		'millisecond' {
			milliseconds, millisecond_remainder := temporal_decimal_div_mod_i64(total, 1000000)
			numbers[7] = bigint_decimal_integer_to_f64(milliseconds)
			remainder = millisecond_remainder
		}
		'microsecond' {
			microseconds, microsecond_remainder := temporal_decimal_div_mod_i64(total, 1000)
			numbers[8] = bigint_decimal_integer_to_f64(microseconds)
			remainder = microsecond_remainder
		}
		else {
			numbers[9] = bigint_decimal_integer_to_f64(total)
			return numbers
		}
	}

	temporal_duration_fill_lower_time_units(mut numbers, remainder, largest)
	return numbers
}

fn temporal_duration_fill_lower_time_units(mut numbers []f64, remainder i64, largest string) {
	mut remaining := remainder
	if largest == 'day' {
		hours := remaining / temporal_duration_ns_per_hour
		numbers[4] = f64(hours)
		remaining %= temporal_duration_ns_per_hour
	}
	if temporal_duration_should_fill_unit(largest, 'minute') {
		minutes := remaining / temporal_duration_ns_per_minute
		numbers[5] = f64(minutes)
		remaining %= temporal_duration_ns_per_minute
	}
	if temporal_duration_should_fill_unit(largest, 'second') {
		seconds := remaining / temporal_duration_ns_per_second
		numbers[6] = f64(seconds)
		remaining %= temporal_duration_ns_per_second
	}
	if temporal_duration_should_fill_unit(largest, 'millisecond') {
		milliseconds := remaining / 1000000
		numbers[7] = f64(milliseconds)
		remaining %= 1000000
	}
	if temporal_duration_should_fill_unit(largest, 'microsecond') {
		microseconds := remaining / 1000
		numbers[8] = f64(microseconds)
		remaining %= 1000
	}
	numbers[9] = f64(remaining)
}

fn temporal_duration_should_fill_unit(largest string, unit string) bool {
	largest_rank := temporal_duration_time_unit_rank(largest)
	unit_rank := temporal_duration_time_unit_rank(unit)
	return largest_rank < unit_rank
}

fn temporal_duration_time_unit_rank(unit string) int {
	return match unit {
		'day' { 0 }
		'hour' { 1 }
		'minute' { 2 }
		'second' { 3 }
		'millisecond' { 4 }
		'microsecond' { 5 }
		else { 6 }
	}
}
