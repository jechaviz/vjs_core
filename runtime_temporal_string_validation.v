module veloscript_core

fn temporal_utc_offset_string_valid(text string) bool {
	if text.len < 5 || (text[0] != `+` && text[0] != `-`) {
		return false
	}
	body := text[1..]
	if body.len < 4 {
		return false
	}
	if !temporal_two_digit_range(body, 0, 23) {
		return false
	}
	if body.len > 2 && body[2] == `:` {
		return temporal_utc_offset_colon_body_valid(body)
	}
	return temporal_utc_offset_compact_body_valid(body)
}

fn temporal_time_zone_string_valid(text string) bool {
	_ := temporal_time_zone_string_id(text) or { return false }
	return true
}

fn temporal_time_zone_string_id(text string) ?string {
	if text.to_upper() == 'UTC' {
		return 'UTC'
	}
	if minutes := temporal_utc_offset_minute_total(text) {
		return temporal_canonical_utc_offset_minutes(minutes)
	}
	return temporal_iso_date_time_time_zone_id(text)
}

fn temporal_utc_offset_minute_string_valid(text string) bool {
	_ := temporal_utc_offset_minute_total(text) or { return false }
	return true
}

fn temporal_utc_offset_whole_minute_total(text string) ?int {
	if minutes := temporal_utc_offset_minute_total(text) {
		return minutes
	}
	if !temporal_utc_offset_string_valid(text) {
		return none
	}
	body := text[1..]
	mut minute_start := 2
	mut second_start := 4
	mut fraction_start := 6
	if body.len > 2 && body[2] == `:` {
		minute_start = 3
		second_start = 6
		fraction_start = 8
	}
	if !temporal_two_digit_range(body, second_start, 0) {
		return none
	}
	if body.len > fraction_start && !temporal_zero_fraction(body[fraction_start + 1..]) {
		return none
	}
	minutes := temporal_two_digit_value(body, 0) * 60 + temporal_two_digit_value(body, minute_start)
	return if text[0] == `-` { -minutes } else { minutes }
}

fn temporal_utc_offset_minute_total(text string) ?int {
	if text.len < 3 || (text[0] != `+` && text[0] != `-`) {
		return none
	}
	body := text[1..]
	if !temporal_two_digit_range(body, 0, 23) {
		return none
	}
	hours := temporal_two_digit_value(body, 0)
	mut minutes := 0
	if body.len == 2 {
		minutes = 0
	} else if body.len == 4 {
		if !temporal_two_digit_range(body, 2, 59) {
			return none
		}
		minutes = temporal_two_digit_value(body, 2)
	} else if body.len == 5 && body[2] == `:` && temporal_two_digit_range(body, 3, 59) {
		minutes = temporal_two_digit_value(body, 3)
	} else {
		return none
	}
	total := hours * 60 + minutes
	return if text[0] == `-` { -total } else { total }
}

fn temporal_iso_date_time_time_zone_string_valid(text string) bool {
	if text.starts_with('-000000-') {
		return false
	}
	time_index := temporal_string_time_separator_index(text)
	if time_index < 0 {
		return false
	}
	return temporal_iso_time_zone_suffix_valid(text[time_index + 1..])
}

fn temporal_iso_date_time_time_zone_id(text string) ?string {
	if !temporal_iso_date_time_time_zone_string_valid(text) {
		return none
	}
	time_index := temporal_string_time_separator_index(text)
	suffix := text[time_index + 1..]
	zone_index := temporal_zone_designator_index(suffix)
	if zone_index < 0 {
		return none
	}
	zone_part := suffix[zone_index..]
	if zone_part[0] == `[` {
		return temporal_time_zone_annotation_id(zone_part)
	}
	if zone_part[0] == `Z` || zone_part[0] == `z` {
		if zone_part.len > 1 && zone_part[1] == `[` {
			return temporal_time_zone_annotation_id(zone_part[1..])
		}
		return 'UTC'
	}
	bracket_index := zone_part.index('[') or { -1 }
	if bracket_index >= 0 {
		return temporal_time_zone_annotation_id(zone_part[bracket_index..])
	}
	offset_minutes := temporal_utc_offset_minute_total(zone_part) or { return none }
	return temporal_canonical_utc_offset_minutes(offset_minutes)
}

fn temporal_string_time_separator_index(text string) int {
	for index, ch in text.bytes() {
		if ch == `T` || ch == `t` {
			return index
		}
	}
	return -1
}

fn temporal_iso_time_zone_suffix_valid(text string) bool {
	zone_index := temporal_zone_designator_index(text)
	if zone_index < 0 {
		return false
	}
	zone_part := text[zone_index..]
	if zone_part[0] == `[` {
		return temporal_time_zone_annotation_valid(zone_part)
	}
	if zone_part[0] == `Z` || zone_part[0] == `z` {
		return temporal_after_zone_designator_valid(zone_part[1..])
	}
	bracket_index := zone_part.index('[') or { -1 }
	offset := if bracket_index >= 0 { zone_part[..bracket_index] } else { zone_part }
	if !temporal_utc_offset_minute_string_valid(offset) {
		return false
	}
	if bracket_index < 0 {
		return true
	}
	return temporal_time_zone_annotation_valid(zone_part[bracket_index..])
}

fn temporal_zone_designator_index(text string) int {
	for index, ch in text.bytes() {
		if ch == `Z` || ch == `z` || ch == `+` || ch == `-` || ch == `[` {
			return index
		}
	}
	return -1
}

fn temporal_after_zone_designator_valid(text string) bool {
	if text == '' {
		return true
	}
	return temporal_time_zone_annotation_valid(text)
}

fn temporal_time_zone_annotation_valid(text string) bool {
	name := temporal_time_zone_annotation_name(text) or { return false }
	_ := temporal_time_zone_annotation_name_id(name) or { return false }
	remainder := temporal_time_zone_annotation_remainder(text) or { return false }
	return temporal_annotation_tail_valid(remainder)
}

fn temporal_time_zone_annotation_id(text string) ?string {
	name := temporal_time_zone_annotation_name(text) or { return none }
	return temporal_time_zone_annotation_name_id(name)
}

fn temporal_time_zone_annotation_name_id(name string) ?string {
	clean := if name.starts_with('!') { name[1..] } else { name }
	if clean.to_upper() == 'UTC' {
		return 'UTC'
	}
	minutes := temporal_utc_offset_minute_total(clean) or { return none }
	return temporal_canonical_utc_offset_minutes(minutes)
}

fn temporal_time_zone_annotation_name(text string) ?string {
	if text.len < 3 || text[0] != `[` {
		return none
	}
	end := text.index(']') or { return none }
	if end <= 1 {
		return none
	}
	return text[1..end]
}

fn temporal_time_zone_annotation_remainder(text string) ?string {
	if text.len < 3 || text[0] != `[` {
		return none
	}
	end := text.index(']') or { return none }
	if end <= 1 {
		return none
	}
	return text[end + 1..]
}

fn temporal_annotation_tail_valid(text string) bool {
	mut index := 0
	mut calendar_count := 0
	mut critical_calendar := false
	for index < text.len {
		if text[index] != `[` {
			return false
		}
		relative_end := text[index..].index(']') or { return false }
		if relative_end <= 1 {
			return false
		}
		raw := text[index + 1..index + relative_end]
		mut content := raw
		critical := raw[0] == `!`
		if critical {
			if raw.len == 1 {
				return false
			}
			content = raw[1..]
		}
		equals := content.index('=') or { -1 }
		if equals >= 0 {
			key := content[..equals]
			if key == '' || equals == content.len - 1 || !temporal_annotation_key_valid(key) {
				return false
			}
			if key == 'u-ca' {
				calendar_count++
				critical_calendar = critical_calendar || critical
			} else if critical {
				return false
			}
		} else {
			return false
		}
		index += relative_end + 1
	}
	return !(calendar_count > 1 && critical_calendar)
}

fn temporal_utc_offset_matches_annotation(offset string, annotation string) bool {
	offset_minutes := temporal_utc_offset_whole_minute_total(offset) or { return false }
	name := temporal_time_zone_annotation_name(annotation) or { return false }
	clean := if name.starts_with('!') { name[1..] } else { name }
	if clean.to_upper() == 'UTC' {
		return offset_minutes == 0
	}
	annotation_minutes := temporal_utc_offset_minute_total(clean) or { return false }
	return offset_minutes == annotation_minutes
}

fn temporal_canonical_utc_offset_minutes(minutes int) string {
	sign := if minutes < 0 { '-' } else { '+' }
	abs_minutes := if minutes < 0 { -minutes } else { minutes }
	return '${sign}${pad_int(abs_minutes / 60, 2)}:${pad_int(abs_minutes % 60, 2)}'
}

fn temporal_zero_fraction(text string) bool {
	if text == '' {
		return false
	}
	for ch in text.bytes() {
		if ch != `0` {
			return false
		}
	}
	return true
}

fn temporal_utc_offset_colon_body_valid(body string) bool {
	if body.len < 5 || body[2] != `:` || !temporal_two_digit_range(body, 3, 59) {
		return false
	}
	if body.len == 5 {
		return true
	}
	if body.len < 8 || body[5] != `:` || !temporal_two_digit_range(body, 6, 59) {
		return false
	}
	if body.len == 8 {
		return true
	}
	return temporal_fractional_suffix_valid(body, 8)
}

fn temporal_utc_offset_compact_body_valid(body string) bool {
	if body.len < 4 || !temporal_two_digit_range(body, 2, 59) {
		return false
	}
	if body.len == 4 {
		return true
	}
	if body.len < 6 || !temporal_two_digit_range(body, 4, 59) {
		return false
	}
	if body.len == 6 {
		return true
	}
	return temporal_fractional_suffix_valid(body, 6)
}

fn temporal_fractional_suffix_valid(text string, dot_index int) bool {
	if text.len <= dot_index + 1 || !temporal_fraction_separator(text[dot_index])
		|| text.len > dot_index + 10 {
		return false
	}
	for index in dot_index + 1 .. text.len {
		if !is_digit_byte(text[index]) {
			return false
		}
	}
	return true
}

fn temporal_two_digit_range(text string, start int, max int) bool {
	if start + 2 > text.len || !is_digit_byte(text[start]) || !is_digit_byte(text[start + 1]) {
		return false
	}
	return temporal_two_digit_value(text, start) <= max
}

fn temporal_two_digit_value(text string, start int) int {
	return (int(text[start]) - int(`0`)) * 10 + int(text[start + 1]) - int(`0`)
}
