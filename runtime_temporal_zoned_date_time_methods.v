module veloscript_core

fn (mut runtime Runtime) temporal_zoned_date_time_with_time_zone_value(receiver Value, args []Value) !Value {
	raw_time_zone := if args.len > 0 { args[0] } else { undefined_value() }
	time_zone := runtime.temporal_zoned_date_time_constructor_time_zone(raw_time_zone)!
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
