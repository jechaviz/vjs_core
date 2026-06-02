module veloscript_core

import math
import strings

const temporal_instant_string_precision_auto = -1
const temporal_instant_string_precision_minute = -2

struct TemporalInstantStringOptions {
	precision             int
	quantum               string
	rounding_mode         string
	offset_minutes        int
	has_time_zone         bool
	time_zone_offset      string
	smallest_unit         string
	fractional_digits     int
	has_fractional_digits bool
}

struct TemporalInstantDateTimeParts {
	date       TemporalPlainDateParts
	hour       int
	minute     int
	second     int
	nanosecond int
}

fn (mut runtime Runtime) temporal_instant_to_string_value(epoch Value, args []Value) !Value {
	options := runtime.temporal_instant_to_string_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	rounded_epoch := temporal_instant_string_rounded_epoch(epoch.text, options)
	return string_value(temporal_instant_iso_string(rounded_epoch, options))
}

fn (mut runtime Runtime) temporal_instant_to_zoned_date_time_iso_value(epoch Value, args []Value) !Value {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind != .str {
		return runtime.throw_type_error('Temporal.Instant.prototype.toZonedDateTimeISO timeZone must be a string')
	}
	id := temporal_time_zone_string_id(value.text) or {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.toZonedDateTimeISO timeZone is invalid')
		return undefined_value()
	}
	return runtime.temporal_zoned_date_time_object(epoch, string_value(id),
		string_value('iso8601'), runtime.current_temporal_zoned_date_time_prototype())
}

fn temporal_instant_string_defaults() TemporalInstantStringOptions {
	return TemporalInstantStringOptions{
		precision:     temporal_instant_string_precision_auto
		quantum:       '1'
		rounding_mode: 'trunc'
	}
}

fn (mut runtime Runtime) temporal_instant_to_string_options(args []Value) !TemporalInstantStringOptions {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .undefined {
		return temporal_instant_string_defaults()
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.Instant.prototype.toString options must be an object')
		return TemporalInstantStringOptions{}
	}
	fractional_digits := runtime.temporal_instant_fractional_second_digits_option(value)!
	if runtime.throwing {
		return TemporalInstantStringOptions{}
	}
	rounding_mode := runtime.temporal_duration_rounding_mode_option_default(value, 'trunc')!
	if runtime.throwing {
		return TemporalInstantStringOptions{}
	}
	smallest_unit := runtime.temporal_instant_to_string_smallest_unit_option(value)!
	if runtime.throwing {
		return TemporalInstantStringOptions{}
	}
	time_zone := runtime.temporal_instant_to_string_time_zone_option(value)!
	if runtime.throwing {
		return TemporalInstantStringOptions{}
	}
	return runtime.temporal_instant_string_validated_options(fractional_digits, rounding_mode,
		smallest_unit, time_zone)!
}

fn (mut runtime Runtime) temporal_instant_fractional_second_digits_option(options Value) !int {
	value := runtime.object_get_property_value(options, 'fractionalSecondDigits')!
	if runtime.throwing || value.kind == .undefined {
		return temporal_instant_string_precision_auto
	}
	if value.kind == .number {
		if !is_finite_number(value.number) {
			runtime.throw_js_error('RangeError',
				'Temporal.Instant fractionalSecondDigits is out of range')
			return temporal_instant_string_precision_auto
		}
		digits := int(math.floor(value.number))
		if digits < 0 || digits > 9 {
			runtime.throw_js_error('RangeError',
				'Temporal.Instant fractionalSecondDigits is out of range')
			return temporal_instant_string_precision_auto
		}
		return digits
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return temporal_instant_string_precision_auto
	}
	if text != 'auto' {
		runtime.throw_js_error('RangeError', 'Temporal.Instant fractionalSecondDigits is invalid')
		return temporal_instant_string_precision_auto
	}
	return temporal_instant_string_precision_auto
}

fn (mut runtime Runtime) temporal_instant_to_string_smallest_unit_option(options Value) !string {
	value := runtime.object_get_property_value(options, 'smallestUnit')!
	if runtime.throwing || value.kind == .undefined {
		return ''
	}
	text := runtime.to_js_string_value(value)!
	if runtime.throwing {
		return ''
	}
	unit := temporal_duration_normalize_total_unit(text)
	if unit == '' {
		return '#invalid'
	}
	return unit
}

fn (mut runtime Runtime) temporal_instant_to_string_time_zone_option(options Value) !TemporalInstantStringOptions {
	value := runtime.object_get_property_value(options, 'timeZone')!
	if runtime.throwing || value.kind == .undefined {
		return TemporalInstantStringOptions{}
	}
	if value.kind != .str {
		runtime.throw_type_error('Temporal.Instant.prototype.toString timeZone must be a string')
		return TemporalInstantStringOptions{}
	}
	id := temporal_time_zone_string_id(value.text) or {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.toString timeZone is invalid')
		return TemporalInstantStringOptions{}
	}
	offset := temporal_instant_string_time_zone_offset(id) or {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.toString timeZone is invalid')
		return TemporalInstantStringOptions{}
	}
	return TemporalInstantStringOptions{
		offset_minutes:   offset
		has_time_zone:    true
		time_zone_offset: temporal_canonical_utc_offset_minutes(offset)
	}
}

fn temporal_instant_string_time_zone_offset(id string) ?int {
	if id == 'UTC' {
		return 0
	}
	return temporal_utc_offset_minute_total(id)
}

fn (mut runtime Runtime) temporal_instant_string_validated_options(fractional_digits int, rounding_mode string, smallest_unit string, time_zone TemporalInstantStringOptions) !TemporalInstantStringOptions {
	if smallest_unit != ''
		&& smallest_unit !in ['minute', 'second', 'millisecond', 'microsecond', 'nanosecond'] {
		runtime.throw_js_error('RangeError',
			'Temporal.Instant.prototype.toString smallestUnit is invalid')
		return TemporalInstantStringOptions{}
	}
	base := if smallest_unit == '' {
		temporal_instant_string_options_from_fractional_digits(fractional_digits, rounding_mode)
	} else {
		temporal_instant_string_options_from_smallest_unit(smallest_unit, rounding_mode)
	}
	return TemporalInstantStringOptions{
		precision:             base.precision
		quantum:               base.quantum
		rounding_mode:         base.rounding_mode
		offset_minutes:        time_zone.offset_minutes
		has_time_zone:         time_zone.has_time_zone
		time_zone_offset:      time_zone.time_zone_offset
		smallest_unit:         smallest_unit
		fractional_digits:     fractional_digits
		has_fractional_digits: fractional_digits != temporal_instant_string_precision_auto
	}
}

fn temporal_instant_string_options_from_fractional_digits(digits int, rounding_mode string) TemporalInstantStringOptions {
	if digits == temporal_instant_string_precision_auto {
		return TemporalInstantStringOptions{
			precision:     temporal_instant_string_precision_auto
			quantum:       '1'
			rounding_mode: rounding_mode
		}
	}
	return TemporalInstantStringOptions{
		precision:     digits
		quantum:       temporal_instant_string_quantum_for_digits(digits)
		rounding_mode: rounding_mode
	}
}

fn temporal_instant_string_options_from_smallest_unit(unit string, rounding_mode string) TemporalInstantStringOptions {
	return match unit {
		'minute' {
			TemporalInstantStringOptions{
				precision:     temporal_instant_string_precision_minute
				quantum:       temporal_duration_ns_per_minute_text
				rounding_mode: rounding_mode
			}
		}
		'second' {
			TemporalInstantStringOptions{
				precision:     0
				quantum:       temporal_duration_ns_per_second_text
				rounding_mode: rounding_mode
			}
		}
		'millisecond' {
			TemporalInstantStringOptions{
				precision:     3
				quantum:       '1000000'
				rounding_mode: rounding_mode
			}
		}
		'microsecond' {
			TemporalInstantStringOptions{
				precision:     6
				quantum:       '1000'
				rounding_mode: rounding_mode
			}
		}
		else {
			TemporalInstantStringOptions{
				precision:     9
				quantum:       '1'
				rounding_mode: rounding_mode
			}
		}
	}
}

fn temporal_instant_string_quantum_for_digits(digits int) string {
	return temporal_duration_increment_for_digits(digits).str()
}

fn temporal_instant_string_rounded_epoch(epoch string, options TemporalInstantStringOptions) string {
	if temporal_decimal_compare_text(options.quantum, '1') <= 0 {
		return epoch
	}
	return temporal_instant_round_epoch(epoch, options.quantum, options.rounding_mode)
}

fn temporal_instant_iso_string(epoch string, options TemporalInstantStringOptions) string {
	shifted_epoch := temporal_instant_string_epoch_with_offset(epoch, options.offset_minutes)
	parts := temporal_instant_date_time_parts_from_epoch(shifted_epoch)
	return temporal_instant_format_date_time(parts, options) +
		temporal_instant_format_offset(options)
}

fn temporal_instant_string_epoch_with_offset(epoch string, offset_minutes int) string {
	if offset_minutes == 0 {
		return epoch
	}
	offset_ns := bigint_decimal_mul_text((i64(offset_minutes) * 60).str(), '1000000000')
	return bigint_decimal_add_text(epoch, offset_ns)
}

fn temporal_instant_date_time_parts_from_epoch(epoch string) TemporalInstantDateTimeParts {
	mut day_text, mut remainder := bigint_decimal_div_mod_text(epoch,
		temporal_duration_ns_per_day_text) or { '0', '0' }
	if bigint_decimal_compare_text(remainder, '0') < 0 {
		day_text = bigint_decimal_sub_text(day_text, '1')
		remainder = bigint_decimal_add_text(remainder, temporal_duration_ns_per_day_text)
	}
	unix_epoch_day := temporal_plain_date_epoch_day(TemporalPlainDateParts{
		year:  1970
		month: 1
		day:   1
	})
	date := temporal_plain_date_from_epoch_day(unix_epoch_day + int(day_text.i64()))
	remainder_i64 := remainder.i64()
	hour := int(remainder_i64 / temporal_nanoseconds_per_hour)
	after_hour := remainder_i64 % temporal_nanoseconds_per_hour
	minute := int(after_hour / temporal_nanoseconds_per_minute)
	after_minute := after_hour % temporal_nanoseconds_per_minute
	second := int(after_minute / temporal_nanoseconds_per_second)
	nanosecond := int(after_minute % temporal_nanoseconds_per_second)
	return TemporalInstantDateTimeParts{
		date:       date
		hour:       hour
		minute:     minute
		second:     second
		nanosecond: nanosecond
	}
}

fn temporal_instant_format_date_time(parts TemporalInstantDateTimeParts, options TemporalInstantStringOptions) string {
	mut out := strings.new_builder(32)
	out.write_string(temporal_instant_format_year(parts.date.year))
	out.write_u8(`-`)
	out.write_string(pad_int(parts.date.month, 2))
	out.write_u8(`-`)
	out.write_string(pad_int(parts.date.day, 2))
	out.write_u8(`T`)
	out.write_string(pad_int(parts.hour, 2))
	out.write_u8(`:`)
	out.write_string(pad_int(parts.minute, 2))
	if options.precision == temporal_instant_string_precision_minute {
		return out.str()
	}
	out.write_u8(`:`)
	out.write_string(pad_int(parts.second, 2))
	fraction := temporal_instant_format_fraction(parts.nanosecond, options.precision)
	if fraction != '' {
		out.write_u8(`.`)
		out.write_string(fraction)
	}
	return out.str()
}

fn temporal_instant_format_year(year int) string {
	if year >= 0 && year <= 9999 {
		return pad_int(year, 4)
	}
	if year < 0 {
		return '-' + pad_int(-year, 6)
	}
	return '+' + pad_int(year, 6)
}

fn temporal_instant_format_fraction(nanosecond int, precision int) string {
	full := pad_int(nanosecond, 9)
	if precision == temporal_instant_string_precision_auto {
		return temporal_instant_trim_fraction(full)
	}
	if precision <= 0 {
		return ''
	}
	return full[..precision]
}

fn temporal_instant_trim_fraction(text string) string {
	mut end := text.len
	for end > 0 && text[end - 1] == `0` {
		end--
	}
	if end == 0 {
		return ''
	}
	return text[..end]
}

fn temporal_instant_format_offset(options TemporalInstantStringOptions) string {
	if !options.has_time_zone {
		return 'Z'
	}
	return options.time_zone_offset
}
