module veloscript_core

fn (mut runtime Runtime) temporal_zoned_date_time_with_time_zone_value(receiver Value, args []Value) !Value {
	raw_time_zone := if args.len > 0 { args[0] } else { undefined_value() }
	time_zone := runtime.temporal_zoned_date_time_method_time_zone(raw_time_zone)!
	if runtime.throwing {
		return undefined_value()
	}
	epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(receiver) or {
		return runtime.throw_type_error('Temporal.ZonedDateTime epochNanoseconds missing')
	}
	calendar := receiver.hidden['calendar'] or { string_value('iso8601') }
	return runtime.temporal_zoned_date_time_object(epoch, time_zone, calendar,
		runtime.current_temporal_zoned_date_time_prototype())
}

fn (mut runtime Runtime) temporal_zoned_date_time_method_time_zone(value Value) !Value {
	if value.kind != .str {
		return runtime.throw_type_error('Temporal.ZonedDateTime timeZone must be a string')
	}
	id := temporal_time_zone_string_id(value.text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	return string_value(id)
}

fn (mut runtime Runtime) temporal_zoned_date_time_to_plain_date_time_value(receiver Value) !Value {
	epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(receiver) or {
		return runtime.throw_type_error('Temporal.ZonedDateTime epochNanoseconds missing')
	}
	time_zone := temporal_zoned_date_time_zone_id_value(receiver)
	offset_minutes := temporal_instant_string_time_zone_offset(time_zone.text) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	local_epoch := temporal_instant_string_epoch_with_offset(epoch.text, offset_minutes)
	parts := temporal_instant_date_time_parts_from_epoch(local_epoch)
	calendar := receiver.hidden['calendar'] or { string_value('iso8601') }
	return runtime.temporal_plain_date_time_object_from_instant_parts(parts, calendar)
}

fn temporal_zoned_date_time_epoch_nanoseconds_value(value Value) Value {
	return temporal_zoned_date_time_epoch_nanoseconds_bigint(value) or { undefined_value() }
}

fn temporal_zoned_date_time_epoch_milliseconds_value(value Value) Value {
	epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(value) or {
		return undefined_value()
	}
	return number_value(temporal_instant_epoch_milliseconds(epoch.text))
}

fn temporal_zoned_date_time_month_code_value(value Value) Value {
	parts := temporal_zoned_date_time_local_parts(value) or { return undefined_value() }
	return string_value('M${pad_int(parts.date.month, 2)}')
}

fn temporal_zoned_date_time_local_field_value(value Value, name string) Value {
	parts := temporal_zoned_date_time_local_parts(value) or { return undefined_value() }
	return match name {
		'year' { number_value(parts.date.year) }
		'month' { number_value(parts.date.month) }
		'day' { number_value(parts.date.day) }
		'hour' { number_value(parts.hour) }
		'minute' { number_value(parts.minute) }
		'second' { number_value(parts.second) }
		'millisecond' { number_value(parts.nanosecond / 1000000) }
		'microsecond' { number_value((parts.nanosecond / 1000) % 1000) }
		'nanosecond' { number_value(parts.nanosecond % 1000) }
		else { undefined_value() }
	}
}

fn temporal_zoned_date_time_offset_value(value Value) Value {
	offset := temporal_zoned_date_time_offset_minutes(value) or { return undefined_value() }
	return string_value(temporal_canonical_utc_offset_minutes(offset))
}

fn temporal_zoned_date_time_offset_nanoseconds_value(value Value) Value {
	offset := temporal_zoned_date_time_offset_minutes(value) or { return undefined_value() }
	return number_value(f64(i64(offset) * 60 * 1000000000))
}

fn temporal_zoned_date_time_local_parts(value Value) ?TemporalInstantDateTimeParts {
	epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(value) or { return none }
	offset := temporal_zoned_date_time_offset_minutes(value) or { return none }
	local_epoch := temporal_instant_string_epoch_with_offset(epoch.text, offset)
	return temporal_instant_date_time_parts_from_epoch(local_epoch)
}

fn temporal_zoned_date_time_offset_minutes(value Value) ?int {
	time_zone := temporal_zoned_date_time_zone_id_value(value)
	if time_zone.kind != .str {
		return none
	}
	return temporal_instant_string_time_zone_offset(time_zone.text)
}
