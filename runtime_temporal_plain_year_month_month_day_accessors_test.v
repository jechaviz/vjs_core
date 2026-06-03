module veloscript_core

fn test_runtime_temporal_plain_year_month_and_month_day_accessors() {
	source := 'var ym = new Temporal.PlainYearMonth(2020, 2); var md = new Temporal.PlainMonthDay(2, 29); var caught = []; for (var action of [function () { Object.getOwnPropertyDescriptor(Temporal.PlainYearMonth.prototype, "year").get.call(md); }, function () { Object.getOwnPropertyDescriptor(Temporal.PlainMonthDay.prototype, "day").get.call(ym); }]) { try { action(); caught.push("none"); } catch (e) { caught.push(e.name); } } [ym.year, ym.month, ym.monthCode, ym.daysInMonth, ym.daysInYear, ym.monthsInYear, ym.inLeapYear, String(ym.era), String(ym.eraYear), md.monthCode, md.day, String(md.month), caught.join(",")].join("|");'
	result := run(source, empty_dom(), strict_policy())
	assert result.value.display() == '2020|2|M02|29|366|12|true|undefined|undefined|M02|29|undefined|TypeError,TypeError'
}
