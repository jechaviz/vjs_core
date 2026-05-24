module veloscript_core

fn test_runtime_date_prototype_methods_are_exposed_and_detachable() {
	source := 'var d = new Date(Date.UTC(2020, 1, 3, 4, 5, 6, 7)); var p = Date.prototype; var names = ["getTime", "getUTCFullYear", "getUTCMonth", "getUTCDate", "getUTCHours", "getUTCMinutes", "getUTCSeconds", "getUTCMilliseconds", "toISOString", "toJSON", "valueOf"]; var readable = names.every(n => typeof p[n] === "function"); readable + ":" + p.getUTCFullYear.call(d) + ":" + p.getUTCMonth.call(d) + ":" + p.getUTCDate.call(d) + ":" + p.getUTCHours.call(d) + ":" + p.getUTCMinutes.call(d) + ":" + p.getUTCSeconds.call(d) + ":" + p.getUTCMilliseconds.call(d) + ":" + p.toISOString.call(d) + ":" + (p.valueOf.call(d) === p.getTime.call(d));'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:2020:1:3:4:5:6:7:2020-02-03T04:05:06.007Z:true'
}

fn test_runtime_date_prototype_invalid_date_edges_are_detachable() {
	source := 'var p = Date.prototype; var bad = new Date(Number("x")); String(p.getUTCFullYear.call(bad)) + ":" + p.toString.call(bad) + ":" + p.toJSON.call(bad);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'NaN:Invalid Date:null'
}
