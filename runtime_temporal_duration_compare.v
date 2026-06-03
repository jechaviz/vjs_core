module veloscript_core

const temporal_nanoseconds_per_day = i64(86400000000000)
const temporal_nanoseconds_per_hour = i64(3600000000000)
const temporal_nanoseconds_per_minute = i64(60000000000)
const temporal_nanoseconds_per_second = i64(1000000000)
const temporal_nanoseconds_per_millisecond = i64(1000000)
const temporal_nanoseconds_per_microsecond = i64(1000)
const temporal_duration_i64_nanosecond_safe_seconds = 9223372036.0
const temporal_duration_large_time_seconds = 1000000000.0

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
	mut relative_to := TemporalPlainDateParts{
		year:  1970
		month: 1
		day:   1
	}
	mut relative_to_source := undefined_value()
	needs_relative_to := temporal_duration_has_calendar_units(left)
		|| temporal_duration_has_calendar_units(right)
	mut has_relative_to := false
	if args.len > 2 && args[2].kind != .undefined {
		relative_to_value := runtime.temporal_duration_relative_to_option(args[2])!
		if runtime.throwing {
			return undefined_value()
		}
		if relative_to_value.kind != .undefined {
			relative_to_source = relative_to_value
			relative_to = runtime.temporal_duration_relative_to_plain_date_parts(relative_to_value)!
			if runtime.throwing {
				return undefined_value()
			}
			has_relative_to = true
		}
	}
	if temporal_duration_parts_equal(left, right) {
		return number_value(0)
	}
	if needs_relative_to && !has_relative_to {
		return runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare relativeTo is required for date units')
	}
	runtime.temporal_duration_validate_zoned_relative_targets(left, right, relative_to_source,
		relative_to)!
	if runtime.throwing {
		return undefined_value()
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

fn (mut runtime Runtime) temporal_duration_relative_to_option(options Value) !Value {
	if !is_ecmascript_object_value(options) {
		runtime.throw_type_error('Temporal.Duration.compare options must be an object')
		return undefined_value()
	}
	return runtime.object_get_property_value(options, 'relativeTo')!
}

fn (mut runtime Runtime) temporal_duration_relative_to_plain_date_parts(value Value) !TemporalPlainDateParts {
	if value.kind == .str {
		return runtime.temporal_duration_relative_to_string_parts(value.text)!
	}
	if value.kind == .object
		&& (value.text == temporal_plain_date_name || value.text == temporal_zoned_date_time_name) {
		return runtime.to_temporal_plain_date_parts(value)!
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.PlainDate value expected')
		return TemporalPlainDateParts{}
	}
	_ := runtime.object_get_property_value(value, 'calendar')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	day_value := runtime.object_get_property_value(value, 'day')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	day := runtime.temporal_duration_relative_to_required_integer(day_value, 'day')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	runtime.temporal_duration_relative_to_optional_number(value, 'hour')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	runtime.temporal_duration_relative_to_optional_number(value, 'microsecond')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	runtime.temporal_duration_relative_to_optional_number(value, 'millisecond')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	runtime.temporal_duration_relative_to_optional_number(value, 'minute')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	month_value := runtime.object_get_property_value(value, 'month')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	month := runtime.temporal_duration_relative_to_required_integer(month_value, 'month')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	month_code := runtime.object_get_property_value(value, 'monthCode')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	if month_code.kind != .undefined {
		_ := runtime.to_js_string_value(month_code)!
		if runtime.throwing {
			return TemporalPlainDateParts{}
		}
	}
	runtime.temporal_duration_relative_to_optional_number(value, 'nanosecond')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	offset := runtime.object_get_property_value(value, 'offset')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	runtime.temporal_duration_relative_to_offset(offset)!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	runtime.temporal_duration_relative_to_optional_number(value, 'second')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	time_zone := runtime.object_get_property_value(value, 'timeZone')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	runtime.temporal_duration_relative_to_time_zone(time_zone)!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	year_value := runtime.object_get_property_value(value, 'year')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	year := runtime.temporal_duration_relative_to_required_integer(year_value, 'year')!
	if runtime.throwing {
		return TemporalPlainDateParts{}
	}
	return runtime.temporal_plain_date_checked_parts(year, month, day)
}

fn (mut runtime Runtime) temporal_duration_relative_to_time_zone(value Value) ! {
	if value.kind == .undefined {
		return
	}
	if value.kind != .str {
		runtime.throw_type_error('Temporal.Duration.compare relativeTo timeZone must be a string')
		return
	}
	if !temporal_time_zone_string_valid(value.text) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare relativeTo timeZone is invalid')
		return
	}
}

fn (mut runtime Runtime) temporal_duration_relative_to_offset(value Value) ! {
	if value.kind == .undefined {
		return
	}
	if is_primitive_value(value) && value.kind != .str {
		runtime.throw_type_error('Temporal.Duration.compare relativeTo offset must be a string')
		return
	}
	offset := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return
	}
	if !temporal_utc_offset_string_valid(offset) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare relativeTo offset is invalid')
		return
	}
}

fn (mut runtime Runtime) temporal_duration_relative_to_optional_number(value Value, name string) ! {
	field := runtime.object_get_property_value(value, name)!
	if runtime.throwing || field.kind == .undefined {
		return
	}
	number := runtime.to_number_value(field)!
	if runtime.throwing {
		return
	}
	if !is_finite_number(number) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare relativeTo ${name} must be finite')
		return
	}
}

fn (mut runtime Runtime) temporal_duration_relative_to_required_integer(value Value, name string) !int {
	if value.kind == .undefined {
		runtime.throw_type_error('Temporal.Duration.compare relativeTo ${name} is required')
		return 0
	}
	number := runtime.to_number_value(value)!
	if runtime.throwing {
		return 0
	}
	if !is_finite_number(number) || !is_integer_number(number) {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare relativeTo ${name} must be an integer')
		return 0
	}
	return int(number)
}

fn temporal_duration_has_calendar_units(parts TemporalDurationParts) bool {
	return parts.years != 0 || parts.months != 0 || parts.weeks != 0
}

fn temporal_duration_has_date_units(parts TemporalDurationParts) bool {
	return temporal_duration_has_calendar_units(parts) || parts.days != 0
}

fn (mut runtime Runtime) temporal_duration_validate_zoned_relative_targets(left TemporalDurationParts, right TemporalDurationParts, relative_to_value Value, relative_to TemporalPlainDateParts) ! {
	if relative_to_value.kind != .object || relative_to_value.text != temporal_zoned_date_time_name {
		return
	}
	runtime.temporal_duration_validate_zoned_relative_target(left, relative_to_value, relative_to)!
	if runtime.throwing {
		return
	}
	runtime.temporal_duration_validate_zoned_relative_target(right, relative_to_value, relative_to)!
}

fn (mut runtime Runtime) temporal_duration_validate_zoned_relative_target(parts TemporalDurationParts, relative_to_value Value, relative_to TemporalPlainDateParts) ! {
	if !temporal_duration_has_date_units(parts) {
		return
	}
	epoch_nanoseconds := temporal_zoned_date_time_epoch_nanoseconds(relative_to_value) or { return }
	target := epoch_nanoseconds + temporal_duration_target_nanosecond_delta(parts, relative_to)
	if !is_finite_number(target) || temporal_abs(target) > temporal_instant_limit_nanoseconds {
		runtime.throw_js_error('RangeError',
			'Temporal.Duration.compare target ZonedDateTime out of range')
		return
	}
}

fn temporal_duration_options_type_valid(options Value) bool {
	return options.kind == .undefined || is_ecmascript_object_value(options)
}

fn temporal_duration_parts_equal(left TemporalDurationParts, right TemporalDurationParts) bool {
	return left.years == right.years && left.months == right.months && left.weeks == right.weeks
		&& left.days == right.days && left.hours == right.hours && left.minutes == right.minutes
		&& left.seconds == right.seconds && left.milliseconds == right.milliseconds
		&& left.microseconds == right.microseconds && left.nanoseconds == right.nanoseconds
}

fn (mut runtime Runtime) temporal_duration_compare_magnitude_checked(parts TemporalDurationParts, relative_to TemporalPlainDateParts) !TemporalDurationMagnitude {
	calendar_days := temporal_duration_calendar_days(parts, relative_to)
	mut magnitude := TemporalDurationMagnitude{}
	if temporal_duration_time_requires_large_path(parts) {
		time_seconds := temporal_duration_time_total_seconds(parts)
		if temporal_abs(calendar_days * 86400 + time_seconds) > temporal_duration_max_seconds {
			runtime.throw_js_error('RangeError',
				'Temporal.Duration.compare normalized duration out of range')
			return TemporalDurationMagnitude{}
		}
		magnitude = temporal_duration_compare_magnitude_from_parts(parts, calendar_days,
			time_seconds)
	} else {
		magnitude = temporal_duration_compare_magnitude_from_safe_time(parts, calendar_days)
	}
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

fn temporal_duration_compare_magnitude_from_safe_time(parts TemporalDurationParts, calendar_days f64) TemporalDurationMagnitude {
	time_nanoseconds := temporal_duration_time_nanoseconds(parts)
	extra_days := temporal_floor_div_i64(time_nanoseconds, temporal_nanoseconds_per_day)
	return TemporalDurationMagnitude{
		days:        calendar_days + f64(extra_days)
		nanoseconds: time_nanoseconds - extra_days * temporal_nanoseconds_per_day
	}
}

fn temporal_duration_compare_magnitude_from_parts(parts TemporalDurationParts, calendar_days f64, time_seconds f64) TemporalDurationMagnitude {
	if temporal_abs(time_seconds) > temporal_duration_i64_nanosecond_safe_seconds {
		return TemporalDurationMagnitude{
			days:        calendar_days + time_seconds / 86400
			nanoseconds: 0
		}
	}
	time_nanoseconds := temporal_duration_time_nanoseconds(parts)
	extra_days := temporal_floor_div_i64(time_nanoseconds, temporal_nanoseconds_per_day)
	return TemporalDurationMagnitude{
		days:        calendar_days + f64(extra_days)
		nanoseconds: time_nanoseconds - extra_days * temporal_nanoseconds_per_day
	}
}

fn temporal_duration_time_requires_large_path(parts TemporalDurationParts) bool {
	return temporal_abs(parts.hours) > temporal_duration_large_time_seconds / 3600
		|| temporal_abs(parts.minutes) > temporal_duration_large_time_seconds / 60
		|| temporal_abs(parts.seconds) > temporal_duration_large_time_seconds
		|| temporal_abs(parts.milliseconds) > temporal_duration_large_time_seconds * 1000
		|| temporal_abs(parts.microseconds) > temporal_duration_large_time_seconds * 1000000
		|| temporal_abs(parts.nanoseconds) > temporal_duration_large_time_seconds * 1000000000
}

fn temporal_duration_calendar_days(parts TemporalDurationParts, relative_to TemporalPlainDateParts) f64 {
	after_year_month := temporal_plain_date_add_year_month(relative_to, int(parts.years),
		int(parts.months))
	start_day := temporal_plain_date_epoch_day(relative_to)
	after_day := temporal_plain_date_epoch_day(after_year_month)
	return f64(after_day - start_day) + parts.weeks * 7 + parts.days
}

fn temporal_duration_time_total_seconds(parts TemporalDurationParts) f64 {
	return parts.hours * 3600 + parts.minutes * 60 + parts.seconds + parts.milliseconds / 1000 +
		parts.microseconds / 1000000 + parts.nanoseconds / 1000000000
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
	return previous * 365 + temporal_floor_div_int(previous, 4) -
		temporal_floor_div_int(previous, 100) + temporal_floor_div_int(previous, 400)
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
