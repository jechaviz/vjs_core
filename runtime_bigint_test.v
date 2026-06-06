module veloscript_core

fn test_runtime_bigint_constructor_and_operators() {
	result := run('var a = BigInt("40"); var b = BigInt(2); typeof a + ":" + (a + b) + ":" + (a * b) + ":" + (a - b);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'bigint:42:80:38'
}

fn test_runtime_bigint_decimal_operators_preserve_large_values() {
	result := run('(864n * 10n**19n) + ":" + (10000000000000000000n + 5n) + ":" + (5n - 10000000000000000000n);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '8640000000000000000000:10000000000000000005:-9999999999999999995'
}

fn test_runtime_bigint_decimal_division_preserves_large_values() {
	source := 'var n = 4503599627370495499999999n * 2n; var d = 24n * 60n * 60n * 1000000000n; (n / d) + ":" + (n % d) + ":" + Number(n / d);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '104249991374:27390999999998:104249991374'
}

fn test_runtime_bigint_to_string_preserves_large_decimal_and_radix_values() {
	source := 'var q = (BigInt(2049_187_497_660) * 100_000_000_000n) / 36n; q.toString() + ":" + BigInt("9223372036854775808").toString(16) + ":" + BigInt(-255).toString(36);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '5692187493500000000000:8000000000000000:-73'
}

fn test_runtime_bigint_relational_preserves_large_decimal_order() {
	source := 'var max = (2n ** 53n) * (10n ** 9n) - 1n; var edge = (2n ** 53n) * 1000000000n; (edge > max) + ":" + (999999999999999999999999n < 1000000000000000000000000n) + ":" + (-1000000000000000000000000n < -999999999999999999999999n);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true'
}

fn test_runtime_bigint_literals() {
	result := run('typeof 1n + ":" + (1n + 2n) + ":" + (-1n) + ":" + 0x10n;', empty_dom(),
		strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'bigint:3:-1:16'
}

fn test_runtime_bigint_static_methods_are_hidden() {
	result := run('typeof BigInt + ":" + typeof BigInt.asUintN + ":" + Object.keys(BigInt).length + ":" + Object.getOwnPropertyNames(BigInt).includes("asIntN");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'function:function:0:true'
}

fn test_runtime_bigint_constructor_and_prototype_metadata() {
	source := 'function isConstructor(f) { try { Reflect.construct(function(){}, [], f); return true; } catch (e) { return false; } } var newName = ""; try { new BigInt({ valueOf: function() { throw new Test262Error(); } }); } catch (e) { newName = e.name; } var desc = Object.getOwnPropertyDescriptor(BigInt.prototype, Symbol.toStringTag); isConstructor(BigInt) + ":" + newName + ":" + (Object.getPrototypeOf(BigInt.prototype) === Object.prototype) + ":" + desc.value + ":" + desc.writable + ":" + desc.enumerable + ":" + desc.configurable;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:TypeError:true:BigInt:false:false:true'
}

fn test_runtime_bigint_rejects_leading_dot_non_integer_numbers() {
	result := run('var names = []; for (var n of [.1, -.1]) { try { BigInt(n); } catch (e) { names.push(e.name); } } names.join(":");',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:RangeError'
}

fn test_runtime_bigint_as_int_uint_n() {
	result := run('BigInt.asUintN(8, BigInt(-1)) + ":" + BigInt.asIntN(8, BigInt(255)) + ":" + BigInt.asUintN(1, -3n) + ":" + BigInt.asIntN(1, 1n) + ":" + BigInt.asUintN(2, -1n) + ":" + BigInt.asIntN(2, 3n) + ":" + BigInt.asIntN(4, 12345678901234567890003n) + ":" + BigInt.asUintN(4, 12345678901234567890003n);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '255:-1:1:-1:3:-1:3:3'
}

fn test_runtime_bigint_static_methods_use_to_index_and_to_bigint() {
	source := 'var calls = []; var bits = { valueOf: function() { calls.push("bits"); return 8; } }; var value = { valueOf: function() { calls.push("value"); return -1n; } }; var primitive = { [Symbol.toPrimitive]: function() { calls.push("primitive"); return 255n; } }; var symbol = ""; try { BigInt.asUintN(Symbol("bits"), 1n); } catch (e) { symbol = e.name; } var missing = ""; try { BigInt.asIntN(8); } catch (e) { missing = e.name; } var negative = ""; try { BigInt.asUintN(-1, 1n); } catch (e) { negative = e.name; } BigInt.asUintN(bits, value) + ":" + BigInt.asIntN(bits, primitive) + ":" + calls.join(",") + ":" + symbol + ":" + missing + ":" + negative;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '255:-1:bits,value,bits,primitive:TypeError:TypeError:RangeError'
}

fn test_runtime_bigint_string_and_strict_equality() {
	result := run('(BigInt("10") === BigInt(10)) + ":" + String(BigInt(7)) + ":" + Boolean(BigInt(0)) + ":" + Boolean(BigInt(1));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:7:false:true'
}

fn test_runtime_bigint_prototype_methods_seed() {
	result := run('BigInt(255).toString(16) + ":" + BigInt(-10).toString() + ":" + BigInt(7).valueOf();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ff:-10:7'
}

fn test_runtime_bigint_to_string_invalid_radix_throws_range_error() {
	result := run('var names = []; for (var r of [0, 1, 37, null]) { try { (1n).toString(r); } catch (e) { names.push(e.name); } } names.join(":");',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'RangeError:RangeError:RangeError:RangeError'
}

fn test_runtime_bigint_value_of_accepts_cross_realm_wrapper() {
	source := 'var other = $262.createRealm().global; var wrapped = other.Object(other.BigInt(0)); BigInt.prototype.valueOf.call(wrapped);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '0'
}

fn test_runtime_bigint_wrapper_string_hint_uses_prototype_getter() {
	source := r'var original = BigInt.prototype.toString; var gets = 0; var calls = 0; Object.defineProperty(BigInt.prototype, "toString", { get: function() { gets++; return function() { calls++; return original.call(this) + "foo"; }; }, configurable: true }); var text = `${Object(1n)}`; var key = ({ "1foo": 7 })[Object(1n)]; text + ":" + key + ":" + gets + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1foo:7:2:2'
}

fn test_runtime_bigint_wrapper_default_hint_prefers_value_of() {
	source := r'var original = BigInt.prototype.toString; var gets = 0; var calls = 0; var toStringFunction = function() { calls++; return original.call(this) + "foo"; }; Object.defineProperty(BigInt.prototype, "toString", { get: () => { ++gets; return toStringFunction; }, configurable: true }); ("" + Object(1n)) + ":" + gets + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '1:0:0'
}

fn test_runtime_bigint_wrapper_default_hint_with_test262_native_assert() {
	source := r'function assert(value, message) { if (!value) throw new Test262Error(message); } assert.sameValue = function() { throw new Test262Error("slow"); }; const BigIntToString = BigInt.prototype.toString; let toStringGets = 0; let toStringCalls = 0; let toStringFunction = function() { ++toStringCalls; return `${BigIntToString.call(this)}foo`; }; Object.defineProperty(BigInt.prototype, "toString", { get: () => { ++toStringGets; return toStringFunction; }, }); assert.sameValue("" + Object(1n), "1", "hint: default"); toStringGets + ":" + toStringCalls;'
	result := run(source, empty_dom(), RuntimePolicy{
		test262_harness_accelerators: true
	})
	assert result.ok, result.error
	assert result.value.display() == '0:0'
}

fn test_runtime_bigint_wrapper_loose_equality_uses_value_of() {
	source := r'var original = BigInt.prototype.valueOf; var gets = 0; var calls = 0; Object.defineProperty(BigInt.prototype, "valueOf", { get: () => { ++gets; return function() { ++calls; return original.call(this) * 2n; }; }, configurable: true }); (Object(1n) == 2n) + ":" + (Object(1n) + 1n) + ":" + gets + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:3:2:2'
}

fn test_runtime_bigint_wrapper_numeric_ops_use_value_of() {
	source := r'var original = BigInt.prototype.valueOf; var gets = 0; var calls = 0; Object.defineProperty(BigInt.prototype, "valueOf", { get: () => { ++gets; return function() { ++calls; return original.call(this) * 2n; }; }, configurable: true }); (Object(2n) * 3n) + ":" + (Object(4n) - 1n) + ":" + gets + ":" + calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '12:7:2:2'
}

fn test_runtime_bigint_string_prefixes_seed() {
	result := run('BigInt("0x10") + ":" + BigInt("0b101") + ":" + BigInt("0o10") + ":" + BigInt("0010");',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '16:5:8:10'
}

fn test_runtime_bigint_prefixed_literals_preserve_unsigned_range() {
	result := run('0x8000000000000000n + ":" + BigInt("0xffffffffffffffff");', empty_dom(),
		strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '9223372036854775808:18446744073709551615'
}

fn test_runtime_bigint_relational_and_unary_minus() {
	result := run('(BigInt(2) < BigInt(3)) + ":" + (BigInt(3) >= BigInt(3)) + ":" + (BigInt(4) > 3) + ":" + (BigInt(4) < Number("x")) + ":" + (-BigInt(5));',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'true:true:true:false:-5'
}

fn test_runtime_bigint_bitwise_seed() {
	result := run('(BigInt(6) & BigInt(3)) + ":" + (BigInt(4) | BigInt(1)) + ":" + (BigInt(6) ^ BigInt(1)) + ":" + (BigInt(5) << BigInt(1)) + ":" + (BigInt(8) >> BigInt(1)) + ":" + ~BigInt(0);',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '2:5:7:10:4:-1'
}

fn test_runtime_bigint_unsigned_shift_rejects_seed() {
	result := run('BigInt(1) >>> BigInt(0);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('BigInt')
}

fn test_runtime_bigint_unary_plus_rejects_number_coercion() {
	result := run('+BigInt(1);', empty_dom(), strict_policy())
	assert !result.ok
	assert result.error.contains('BigInt')
}
