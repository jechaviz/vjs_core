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
	if text == 'UTC' || temporal_utc_offset_minute_string_valid(text) {
		return true
	}
	return temporal_iso_date_time_time_zone_string_valid(text)
}

fn temporal_utc_offset_minute_string_valid(text string) bool {
	if text.len < 5 || (text[0] != `+` && text[0] != `-`) {
		return false
	}
	body := text[1..]
	if !temporal_two_digit_range(body, 0, 23) {
		return false
	}
	if body.len == 4 {
		return temporal_two_digit_range(body, 2, 59)
	}
	return body.len == 5 && body[2] == `:` && temporal_two_digit_range(body, 3, 59)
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
	if text.len < 3 || text[0] != `[` || text[text.len - 1] != `]` {
		return false
	}
	name := text[1..text.len - 1]
	return name == 'UTC' || temporal_utc_offset_minute_string_valid(name)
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
	if text.len <= dot_index + 1 || text[dot_index] != `.` || text.len > dot_index + 10 {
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
	value := (int(text[start]) - int(`0`)) * 10 + int(text[start + 1]) - int(`0`)
	return value <= max
}
