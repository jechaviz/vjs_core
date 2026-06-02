module veloscript_core

import strings

struct TemporalZonedDateTimeStringOptions {
	instant        TemporalInstantStringOptions
	show_calendar  string
	show_time_zone string
	show_offset    string
}

fn temporal_zoned_date_time_string_defaults() TemporalZonedDateTimeStringOptions {
	return TemporalZonedDateTimeStringOptions{
		instant:        temporal_instant_string_defaults()
		show_calendar:  'auto'
		show_time_zone: 'auto'
		show_offset:    'auto'
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_to_string_value(receiver Value, args []Value) !Value {
	options := runtime.temporal_zoned_date_time_to_string_options(args)!
	if runtime.throwing {
		return undefined_value()
	}
	text := temporal_zoned_date_time_string_with_options(receiver, options) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	return string_value(text)
}

fn (mut runtime Runtime) temporal_zoned_date_time_to_string_options(args []Value) !TemporalZonedDateTimeStringOptions {
	value := if args.len > 0 { args[0] } else { undefined_value() }
	if value.kind == .undefined {
		return temporal_zoned_date_time_string_defaults()
	}
	if !is_ecmascript_object_value(value) {
		runtime.throw_type_error('Temporal.ZonedDateTime.prototype.toString options must be an object')
		return TemporalZonedDateTimeStringOptions{}
	}
	calendar_name := runtime.temporal_zoned_date_time_string_option(value, 'calendarName', [
		'auto',
		'always',
		'never',
		'critical',
	], 'auto')!
	fractional_digits := runtime.temporal_instant_fractional_second_digits_option(value)!
	offset := runtime.temporal_zoned_date_time_string_option(value, 'offset', ['auto', 'never'],
		'auto')!
	rounding_mode := runtime.temporal_duration_rounding_mode_option_default(value, 'trunc')!
	smallest_unit := runtime.temporal_instant_to_string_smallest_unit_option(value)!
	time_zone_name := runtime.temporal_zoned_date_time_string_option(value, 'timeZoneName', [
		'auto',
		'never',
		'critical',
	], 'auto')!
	if runtime.throwing {
		return TemporalZonedDateTimeStringOptions{}
	}
	instant := runtime.temporal_instant_string_validated_options(fractional_digits, rounding_mode,
		smallest_unit, TemporalInstantStringOptions{})!
	if runtime.throwing {
		return TemporalZonedDateTimeStringOptions{}
	}
	return TemporalZonedDateTimeStringOptions{
		instant:        instant
		show_calendar:  calendar_name
		show_time_zone: time_zone_name
		show_offset:    offset
	}
}

fn temporal_zoned_date_time_iso_string(value Value) ?string {
	return temporal_zoned_date_time_string_with_options(value,
		temporal_zoned_date_time_string_defaults())
}

fn temporal_zoned_date_time_string_with_options(value Value, options TemporalZonedDateTimeStringOptions) ?string {
	epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(value) or { return none }
	offset := temporal_zoned_date_time_offset_minutes(value) or { return none }
	time_zone := temporal_zoned_date_time_zone_id_value(value)
	if time_zone.kind != .str {
		return none
	}
	base := options.instant
	instant_options := TemporalInstantStringOptions{
		precision:             base.precision
		quantum:               base.quantum
		rounding_mode:         base.rounding_mode
		offset_minutes:        offset
		has_time_zone:         true
		time_zone_offset:      temporal_canonical_utc_offset_minutes(offset)
		smallest_unit:         base.smallest_unit
		fractional_digits:     base.fractional_digits
		has_fractional_digits: base.has_fractional_digits
	}
	rounded_epoch := temporal_instant_string_rounded_epoch(epoch.text, instant_options)
	shifted_epoch := temporal_instant_string_epoch_with_offset(rounded_epoch, offset)
	parts := temporal_instant_date_time_parts_from_epoch(shifted_epoch)
	mut text := strings.new_builder(64)
	text.write_string(temporal_instant_format_date_time(parts, instant_options))
	if options.show_offset != 'never' {
		text.write_string(temporal_instant_format_offset(instant_options))
	}
	if options.show_time_zone == 'auto' {
		text.write_u8(`[`)
		text.write_string(time_zone.text)
		text.write_u8(`]`)
	} else if options.show_time_zone == 'critical' {
		text.write_string('[!')
		text.write_string(time_zone.text)
		text.write_u8(`]`)
	}
	calendar := temporal_zoned_date_time_calendar_id_text(value)
	if options.show_calendar == 'always' || options.show_calendar == 'critical'
		|| (options.show_calendar == 'auto' && calendar != 'iso8601') {
		text.write_u8(`[`)
		if options.show_calendar == 'critical' {
			text.write_u8(`!`)
		}
		text.write_string('u-ca=')
		text.write_string(calendar)
		text.write_u8(`]`)
	}
	return text.str()
}

fn temporal_zoned_date_time_calendar_id_text(value Value) string {
	calendar := temporal_calendar_id_value(value)
	if calendar.kind == .str {
		return calendar.text
	}
	return 'iso8601'
}
