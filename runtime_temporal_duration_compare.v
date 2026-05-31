module veloscript_core

const temporal_nanoseconds_per_day = i64(86400000000000)
const temporal_nanoseconds_per_hour = i64(3600000000000)
const temporal_nanoseconds_per_minute = i64(60000000000)
const temporal_nanoseconds_per_second = i64(1000000000)
const temporal_nanoseconds_per_millisecond = i64(1000000)
const temporal_nanoseconds_per_microsecond = i64(1000)

struct TemporalDurationMagnitude {
	days        f64
	nanoseconds i64
}

fn (mut runtime Runtime) temporal_duration_compare_values(args []Value) !Value {
	first := if args.len > 0 { args[0] } else { undefined_value() }
	second := if args.len > 1 { args[1] } else { undefined_value() }
	left := runtime.to_temporal_duration_parts(first)!
	if runtime.throwing {
		return undefined_value()
	}
	right := runtime.to_temporal_duration_parts(second)!
	if runtime.throwing {
		return undefined_value()
	}
	if args.len > 2 && !temporal_duration_options_type_valid(args[2]) {
		return runtime.throw_type_error('Temporal.Duration.compare options must be an object')
	}
	if temporal_duration_parts_equal(left, right) {
		return number_value(0)
	}
	mut relative_to := TemporalPlainDateParts{
		year:  1970
		month: 1
		day:   1
	}
	needs_relative_to := temporal_duration_has_calendar_units(left)
		|| temporal_duration_has_calendar_units(right)
	if needs_relative_to {
		options := if args.len > 2 { args[2] } else { undefined_value() }
		if options.kind == .undefined {
			return runtime.throw_js_error('RangeError',
				'Temporal.Duration.compare relativeTo is required for date units')
		}
		relative_to = runtime.temporal_duration_relative_to_plain_date(options)!
		if runtime.throwing {
			return undefined_value()
		}
	}
	left_magnitude := runtime.temporal_duration_compare_magnitude_checked(left, relative_to)!
	if runtime.throwing {
		return undefined_value()
	}
	right_magnitude := runtime.temporal_duration_compare_magnitude_checked(right, relative_to)!
	if runtime.throwing {
		return undefined_value()
	}
	if left_magnitude.days < right_magnitude.days {
		return number_value(-1)
	}
	if left_magnitude.days > right_magnitude.days {
		return number_value(1)
	}
	if left_magnitude.nanoseconds < right_magnitude.nanoseconds {
		return number_value(-1)
	}
	if left_magnitude.nanoseconds > right_magnitude.nanoseconds {
		return number_value(1)
	}
	return number_value(0)
}

fn (mut runtime Runtime) temporal_duration_relative_to_plain_date(options Value) !TemporalPlainDateParts {
	if !is_ecmascript_object_value(options) {
		runtime.throw_type_error('Temporal.Duration.compare options must be an object')
		return TemporalPlainDateParts{}
	}
	relative_to := runtime.object_get_property_value(options, 'relativeTo')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	if relative_to.kind == .undefined {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare relativeTo is required for date units')
		return TemporalPlainDateParts{}
	}
	return runtime.to_temporal_plain_date_parts(relative_to)!
}

fn temporal_duration_has_calendar_units(parts TemporalDurationParts) bool {
	return parts.years != 0 || parts.months != 0 || parts.weeks != 0
}

fn temporal_duration_options_type_valid(options Value) bool {
	return options.kind == .undefined || is_ecmascript_object_value(options)
}

fn temporal_duration_parts_equal(left TemporalDurationParts, right TemporalDurationParts) bool {
	left_numbers := temporal_duration_numbers(left)
	right_numbers := temporal_duration_numbers(right)
	for index, left_number in left_numbers {
		if left_number != right_numbers[index] {
			return false
		}
	}
	return true
}

fn (mut runtime Runtime) temporal_duration_compare_magnitude_checked(parts TemporalDurationParts, relative_to TemporalPlainDateParts) !TemporalDurationMagnitude {
	magnitude := temporal_duration_compare_magnitude(parts, relative_to)
	if temporal_abs(temporal_duration_magnitude_total_seconds(magnitude)) > temporal_duration_max_seconds {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare normalized duration out of range')
		return TemporalDurationMagnitude{}
	}
	return magnitude
}

fn temporal_duration_magnitude_total_seconds(magnitude TemporalDurationMagnitude) f64 {
	return magnitude.days * 86400 + f64(magnitude.nanoseconds) / 1000000000
}

fn temporal_duration_compare_magnitude(parts TemporalDurationParts, relative_to TemporalPlainDateParts) TemporalDurationMagnitude {
	mut days := temporal_duration_calendar_days(parts, relative_to)
	time_nanoseconds := temporal_duration_time_nanoseconds(parts)
	extra_days := temporal_floor_div_i64(time_nanoseconds, temporal_nanoseconds_per_day)
	return TemporalDurationMagnitude{
		days:        days + f64(extra_days)
		nanoseconds: time_nanoseconds - extra_days * temporal_nanoseconds_per_day
	}
}

fn temporal_duration_calendar_days(parts TemporalDurationParts, relative_to TemporalPlainDateParts) f64 {
	after_year_month := temporal_plain_date_add_year_month(relative_to, int(parts.years),
		int(parts.months))
	start_day := temporal_plain_date_epoch_day(relative_to)
	after_day := temporal_plain_date_epoch_day(after_year_month)
	return f64(after_day - start_day) + parts.weeks * 7 + parts.days
}

fn temporal_duration_time_nanoseconds(parts TemporalDurationParts) i64 {
	return i64(parts.hours) * temporal_nanoseconds_per_hour +
		i64(parts.minutes) * temporal_nanoseconds_per_minute +
		i64(parts.seconds) * temporal_nanoseconds_per_second +
		i64(parts.milliseconds) * temporal_nanoseconds_per_millisecond +
		i64(parts.microseconds) * temporal_nanoseconds_per_microsecond + i64(parts.nanoseconds)
}

fn temporal_plain_date_add_year_month(date TemporalPlainDateParts, years int, months int) TemporalPlainDateParts {
	total_months := date.year * 12 + (date.month - 1) + years * 12 + months
	year := temporal_floor_div_int(total_months, 12)
	month := temporal_floor_mod_int(total_months, 12) + 1
	day_limit := temporal_plain_date_days_in_month(year, month)
	return TemporalPlainDateParts{
		year:  year
		month: month
		day:   if date.day > day_limit { day_limit } else { date.day }
	}
}

fn temporal_plain_date_epoch_day(date TemporalPlainDateParts) int {
	return temporal_plain_date_days_before_year(date.year) +
		temporal_plain_date_day_of_year(date.year, date.month, date.day) - 1
}

fn temporal_plain_date_days_before_year(year int) int {
	previous := year - 1
	return previous * 365 + previous / 4 - previous / 100 + previous / 400
}

fn temporal_plain_date_day_of_year(year int, month int, day int) int {
	mut total := day
	for current_month in 1 .. month {
		total += temporal_plain_date_days_in_month(year, current_month)
	}
	return total
}

fn temporal_floor_div_int(value int, divisor int) int {
	mut quotient := value / divisor
	remainder := value % divisor
	if remainder < 0 {
		quotient--
	}
	return quotient
}

fn temporal_floor_mod_int(value int, divisor int) int {
	remainder := value % divisor
	if remainder < 0 {
		return remainder + divisor
	}
	return remainder
}

fn temporal_floor_div_i64(value i64, divisor i64) i64 {
	mut quotient := value / divisor
	remainder := value % divisor
	if remainder < 0 {
		quotient--
	}
	return quotient
}
