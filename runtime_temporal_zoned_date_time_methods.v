module veloscript_core

const temporal_zoned_date_time_local_cache_prefix = '[[Temporal.ZonedDateTime.localCache.'

fn temporal_zoned_date_time_cache_local_fields(mut hidden map[string]Value) {
	epoch := hidden['epochNanoseconds'] or { return }
	time_zone := hidden['timeZone'] or { return }
	if epoch.kind != .bigint || time_zone.kind != .str {
		return
	}
	offset := temporal_instant_string_time_zone_offset(time_zone.text) or { return }
	local_epoch := temporal_instant_string_epoch_with_offset(epoch.text, offset)
	parts := temporal_instant_date_time_parts_from_epoch(local_epoch)
	temporal_zoned_date_time_store_local_cache(mut hidden, parts)
}

fn temporal_zoned_date_time_store_local_cache(mut hidden map[string]Value, parts TemporalInstantDateTimeParts) {
	hidden[temporal_zoned_date_time_local_cache_key('year')] = number_value(parts.date.year)
	hidden[temporal_zoned_date_time_local_cache_key('month')] = number_value(parts.date.month)
	hidden[temporal_zoned_date_time_local_cache_key('day')] = number_value(parts.date.day)
	hidden[temporal_zoned_date_time_local_cache_key('hour')] = number_value(parts.hour)
	hidden[temporal_zoned_date_time_local_cache_key('minute')] = number_value(parts.minute)
	hidden[temporal_zoned_date_time_local_cache_key('second')] = number_value(parts.second)
	hidden[temporal_zoned_date_time_local_cache_key('millisecond')] =
		number_value(parts.nanosecond / 1000000)
	hidden[temporal_zoned_date_time_local_cache_key('microsecond')] =
		number_value((parts.nanosecond / 1000) % 1000)
	hidden[temporal_zoned_date_time_local_cache_key('nanosecond')] =
		number_value(parts.nanosecond % 1000)
}

fn temporal_zoned_date_time_local_cache_key(name string) string {
	return temporal_zoned_date_time_local_cache_prefix + name + ']]'
}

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

fn (mut runtime Runtime) temporal_zoned_date_time_with_calendar_value(receiver Value, args []Value) !Value {
	raw_calendar := if args.len > 0 { args[0] } else { undefined_value() }
	calendar := runtime.temporal_zoned_date_time_calendar_from_value(raw_calendar)!
	if runtime.throwing {
		return undefined_value()
	}
	epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(receiver) or {
		return runtime.throw_type_error('Temporal.ZonedDateTime epochNanoseconds missing')
	}
	time_zone := receiver.hidden['timeZone'] or { string_value('UTC') }
	return runtime.temporal_zoned_date_time_object(epoch, time_zone, string_value(calendar),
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

fn (mut runtime Runtime) temporal_zoned_date_time_calendar_from_value(calendar Value) !string {
	if calendar.kind == .str {
		if temporal_zoned_date_time_calendar_string_valid(calendar.text) {
			return 'iso8601'
		}
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime calendar is invalid')
		return ''
	}
	if temporal_zoned_date_time_calendar_object_like(calendar) {
		id := temporal_calendar_id_value(calendar)
		if id.kind == .str && temporal_ascii_equals_ignore_case(id.text, 'iso8601') {
			return 'iso8601'
		}
	}
	runtime.throw_type_error('Temporal.ZonedDateTime calendar must be a string')
	return ''
}

fn (mut runtime Runtime) temporal_zoned_date_time_to_plain_date_time_value(receiver Value) !Value {
	parts := temporal_zoned_date_time_local_parts(receiver) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	calendar := receiver.hidden['calendar'] or { string_value('iso8601') }
	return runtime.temporal_plain_date_time_object_from_instant_parts(parts, calendar)
}

fn (mut runtime Runtime) temporal_zoned_date_time_to_instant_value(receiver Value) !Value {
	epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(receiver) or {
		return runtime.throw_type_error('Temporal.ZonedDateTime epochNanoseconds missing')
	}
	return runtime.temporal_instant_object(epoch, runtime.current_temporal_instant_prototype())
}

fn (mut runtime Runtime) temporal_zoned_date_time_to_plain_date_value(receiver Value) !Value {
	parts := temporal_zoned_date_time_local_parts(receiver) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	return runtime.temporal_plain_date_object(parts.date,
		runtime.current_temporal_plain_date_prototype())
}

fn (mut runtime Runtime) temporal_zoned_date_time_to_plain_time_value(receiver Value) !Value {
	parts := temporal_zoned_date_time_local_parts(receiver) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	return runtime.temporal_plain_time_object(TemporalPlainTimeParts{
		hour:        parts.hour
		minute:      parts.minute
		second:      parts.second
		millisecond: parts.nanosecond / 1000000
		microsecond: (parts.nanosecond / 1000) % 1000
		nanosecond:  parts.nanosecond % 1000
	}, runtime.current_temporal_plain_time_prototype())
}

fn (mut runtime Runtime) temporal_zoned_date_time_to_json_value(receiver Value) !Value {
	text := temporal_zoned_date_time_iso_string(receiver) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	return string_value(text)
}

fn (mut runtime Runtime) temporal_zoned_date_time_equals_value(receiver Value, args []Value) !Value {
	other := if args.len > 0 { args[0] } else { undefined_value() }
	left := runtime.temporal_zoned_date_time_comparable_from_value(receiver)!
	if runtime.throwing {
		return undefined_value()
	}
	right := runtime.temporal_zoned_date_time_comparable_from_value(other)!
	if runtime.throwing {
		return undefined_value()
	}
	return bool_value(
		bigint_decimal_compare_text(left.epoch_nanoseconds, right.epoch_nanoseconds) == 0
		&& left.time_zone == right.time_zone && left.calendar == right.calendar)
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

fn temporal_zoned_date_time_iso_calendar_field_value(value Value, name string) Value {
	parts := temporal_zoned_date_time_local_parts(value) or { return undefined_value() }
	date := parts.date
	return match name {
		'dayOfWeek' { number_value(temporal_iso_day_of_week(date)) }
		'dayOfYear' { number_value(temporal_plain_date_day_of_year(date.year, date.month, date.day)) }
		'daysInWeek' { number_value(7) }
		'daysInMonth' { number_value(temporal_plain_date_days_in_month(date.year, date.month)) }
		'daysInYear' { number_value(temporal_iso_days_in_year(date.year)) }
		'monthsInYear' { number_value(12) }
		'inLeapYear' { bool_value(temporal_plain_date_is_leap_year(date.year)) }
		'weekOfYear' { number_value(temporal_iso_week_of_year(date).week) }
		'yearOfWeek' { number_value(temporal_iso_week_of_year(date).year) }
		'era', 'eraYear' { undefined_value() }
		else { undefined_value() }
	}
}

fn (mut runtime Runtime) temporal_zoned_date_time_hours_in_day_value(value Value) !Value {
	parts := temporal_zoned_date_time_local_parts(value) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	offset := temporal_zoned_date_time_offset_minutes(value) or {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime timeZone is invalid')
		return undefined_value()
	}
	runtime.temporal_zoned_date_time_validate_start_of_day(parts.date, offset)!
	tomorrow := temporal_plain_date_add_days(parts.date, 1)
	runtime.temporal_zoned_date_time_validate_start_of_day(tomorrow, offset)!
	if runtime.throwing {
		return undefined_value()
	}
	return number_value(24)
}

fn (mut runtime Runtime) temporal_zoned_date_time_validate_start_of_day(date TemporalPlainDateParts, offset int) ! {
	epoch := temporal_zoned_date_time_epoch_nanoseconds_from_fields(TemporalZonedDateTimeBagFields{
		year:           date.year
		month:          date.month
		day:            date.day
		offset_minutes: offset
	})
	if !bigint_decimal_integer_abs_lte(epoch, temporal_instant_limit_nanoseconds_text) {
		runtime.throw_js_error('RangeError', 'Temporal.ZonedDateTime start of day is invalid')
	}
}

fn temporal_zoned_date_time_local_parts(value Value) ?TemporalInstantDateTimeParts {
	if cached := temporal_zoned_date_time_cached_local_parts(value) {
		return cached
	}
	epoch := temporal_zoned_date_time_epoch_nanoseconds_bigint(value) or { return none }
	offset := temporal_zoned_date_time_offset_minutes(value) or { return none }
	local_epoch := temporal_instant_string_epoch_with_offset(epoch.text, offset)
	return temporal_instant_date_time_parts_from_epoch(local_epoch)
}

fn temporal_zoned_date_time_cached_local_parts(value Value) ?TemporalInstantDateTimeParts {
	year := temporal_zoned_date_time_cached_local_int(value, 'year') or { return none }
	month := temporal_zoned_date_time_cached_local_int(value, 'month') or { return none }
	day := temporal_zoned_date_time_cached_local_int(value, 'day') or { return none }
	hour := temporal_zoned_date_time_cached_local_int(value, 'hour') or { return none }
	minute := temporal_zoned_date_time_cached_local_int(value, 'minute') or { return none }
	second := temporal_zoned_date_time_cached_local_int(value, 'second') or { return none }
	millisecond := temporal_zoned_date_time_cached_local_int(value, 'millisecond') or {
		return none
	}
	microsecond := temporal_zoned_date_time_cached_local_int(value, 'microsecond') or {
		return none
	}
	nanosecond := temporal_zoned_date_time_cached_local_int(value, 'nanosecond') or { return none }
	return TemporalInstantDateTimeParts{
		date:       TemporalPlainDateParts{
			year:  year
			month: month
			day:   day
		}
		hour:       hour
		minute:     minute
		second:     second
		nanosecond: millisecond * 1000000 + microsecond * 1000 + nanosecond
	}
}

fn temporal_zoned_date_time_cached_local_int(value Value, name string) ?int {
	field := value.hidden[temporal_zoned_date_time_local_cache_key(name)] or { return none }
	if field.kind != .number {
		return none
	}
	return int(field.number)
}

fn temporal_zoned_date_time_offset_minutes(value Value) ?int {
	time_zone := temporal_zoned_date_time_zone_id_value(value)
	if time_zone.kind != .str {
		return none
	}
	return temporal_instant_string_time_zone_offset(time_zone.text)
}
