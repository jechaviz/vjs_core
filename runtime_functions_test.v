module veloscript_core

fn test_runtime_function_constructor_uses_runtime_to_string() {
	source := 'var calls = []; function arg(label, text) { return { toString: function(){ calls.push(label); return text; } }; } var symbol = ""; try { Function(Symbol("x"), ""); } catch (e) { symbol = e.name; } var fn = Function(arg("p", "x"), arg("b", "return x + 1;")); var nf = new Function(arg("np", "x"), arg("nb", "return x + 2;")); var rf = Reflect.construct(Function, [arg("rp", "x"), arg("rb", "return x + 3;")]); calls.join(",") + ":" + fn(4) + ":" + nf(4) + ":" + rf(4) + ":" + symbol;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'p,b,np,nb,rp,rb:5:6:7:TypeError'
}

fn test_runtime_function_constructor_preserves_to_string_source() {
	source := 'var fn = Function("a", " /* a */ b, c /* b */ //", "/* c */ ; /* d */ //"); fn.toString();'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function anonymous(a, /* a */ b, c /* b */ //\n) {\n/* c */ ; /* d */ //\n}'
}

fn test_runtime_function_constructor_rejects_strict_duplicate_params() {
	source := 'var a = ""; var b = ""; try { new Function("x", "y", "x", "\\"use strict\\"; return 0;"); } catch (e) { a = e.name; } try { Function("p", "p", "\\"use strict\\";"); } catch (e) { b = e.name; } a + ":" + b;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'SyntaxError:SyntaxError'
}

fn test_runtime_dynamic_function_inherits_function_constructor() {
	result := run('var f = new Function("x", "return x;"); (f.constructor === Function) + ":" + f(42);',
		empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:42'
}

fn test_runtime_function_constructor_metadata_and_reserved_params() {
	source := 'var caught = ""; try { new Function(null, "return true;"); } catch (e) { caught = e.name + ":" + (e instanceof SyntaxError); } var d = Object.getOwnPropertyDescriptor(Function, "prototype"); var side = 0; var protoCall = Function.prototype(side = 1); Function.hasOwnProperty("length") + ":" + Function.length + ":" + Function.prototype.constructor.length + ":" + d.writable + ":" + d.configurable + ":" + protoCall + ":" + side + ":" + (Object.getPrototypeOf(Function.prototype) === Object.prototype) + ":" + Object.prototype.toString.call(Function.prototype) + ":" + caught;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:1:1:false:false:undefined:1:true:[object Function]:SyntaxError:true'
}

fn test_runtime_function_prototype_metadata_descriptors_and_order() {
	source := 'var ld = Object.getOwnPropertyDescriptor(Function.prototype, "length"); var nd = Object.getOwnPropertyDescriptor(Function.prototype, "name"); var names = Object.getOwnPropertyNames(Function.prototype); [Function.prototype.hasOwnProperty("length"), ld.value, ld.writable, ld.enumerable, ld.configurable, Function.prototype.hasOwnProperty("name"), nd.value, nd.writable, nd.enumerable, nd.configurable, names.indexOf("name") === names.indexOf("length") + 1].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:0:false:false:true:true::false:false:true:true'
}

fn test_runtime_dynamic_function_reflect_construct_cross_realm_prototypes() {
	source := 'var realmA = $262.createRealm().global; realmA.calls = 0; var realmB = $262.createRealm().global; var newTarget = new realmB.Function(); newTarget.prototype = null; var fn = Reflect.construct(realmA.Function, ["calls += 1;"], newTarget); (Object.getPrototypeOf(fn) === realmB.Function.prototype) + ":" + (Object.getPrototypeOf(fn.prototype) === realmA.Object.prototype) + ":" + (new fn() instanceof realmA.Object) + ":" + realmA.calls;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'true:true:true:1'
}

fn test_runtime_function_symbol_has_instance_surface_and_semantics() {
	source := 'function Test262Error(){ this.name = "Test262Error"; } var h = Function.prototype[Symbol.hasInstance]; var d = Object.getOwnPropertyDescriptor(Function.prototype, Symbol.hasInstance); var ld = Object.getOwnPropertyDescriptor(h, "length"); var nd = Object.getOwnPropertyDescriptor(h, "name"); function C(){} var c = new C(); var bound = C.bind(); function N(){} N.prototype = null; var typeErr = ""; try { h.call(N, {}); } catch(e) { typeErr = e.name; } var proxyErr = ""; var proxy = new Proxy({}, { getPrototypeOf: function(){ throw new Test262Error(); } }); try { C[Symbol.hasInstance](proxy); } catch(e) { proxyErr = e.name; } [typeof h, h.name, h.length, d.writable, d.enumerable, d.configurable, ld.writable, ld.configurable, nd.value, nd.writable, nd.configurable, h.call({}, c), h.call(C, c), bound[Symbol.hasInstance](c), h.call(C, Object.create(null)), h.call(C, 1), typeErr, proxyErr, Object.getOwnPropertySymbols(Function.prototype)[0] === Symbol.hasInstance].join(":");'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:[Symbol.hasInstance]:1:false:false:false:false:true:[Symbol.hasInstance]:false:true:false:true:true:false:false:TypeError:Test262Error:true'
}

fn test_runtime_function_apply_inherits_from_function_prototype_and_binds_global_this() {
	source := 'var proto = Function(); function FACTORY(){} FACTORY.prototype = proto; var obj = new FACTORY(); var inherited = typeof obj.apply; var thrown = ""; try { obj.apply(); } catch(e) { thrown = e.name + ":" + (e instanceof TypeError); } Function("this.field=\\"strawberry\\"").apply(); inherited + ":" + thrown + ":" + this.field;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:TypeError:true:strawberry'
}

fn test_runtime_function_apply_boxes_non_strict_primitive_this_arg() {
	source := 'var obj = 1; var retobj = Function("this.touched = true; return this;").apply(obj); typeof obj.touched + ":" + retobj.touched + ":" + Object.prototype.toString.call(retobj);'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'undefined:true:[object Number]'
}

fn test_runtime_function_prototype_arguments_is_restricted_accessor() {
	source := 'var d = Object.getOwnPropertyDescriptor(Function.prototype, "arguments"); var callee = (function(){ "use strict"; return Object.getOwnPropertyDescriptor(arguments, "callee").get; })(); var getErr = ""; try { Function.prototype.arguments; } catch(e) { getErr = e.name + ":" + (e instanceof TypeError); } var setErr = ""; try { Function.prototype.arguments = 1; } catch(e) { setErr = e.name + ":" + (e instanceof TypeError); } typeof d.get + ":" + (d.get === d.set) + ":" + (d.get === callee) + ":" + d.enumerable + ":" + d.configurable + ":" + getErr + ":" + setErr;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'function:true:true:false:true:TypeError:true:TypeError:true'
}

fn test_runtime_function_caller_rejects_strict_caller() {
	source := 'function g() { return g.caller; } function f() { "use strict"; return g(); } var seen = ""; try { f(); } catch (e) { seen = e.name + ":" + (e instanceof TypeError); } seen;'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == 'TypeError:true'
}

fn test_runtime_for_loop_updates_state() {
	result := run('var sum = 0; for (var i = 0; i < 4; i = i + 1) { sum = sum + i; } sum;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_for_loop_accepts_single_statement_body() {
	source := 'var obj = { length: 2 }; var arr = [3, 4]; for (var i = 0; i < obj.length; i++) obj[i] = arr[i]; obj[0] + ":" + obj[1];'
	result := run(source, empty_dom(), strict_policy())
	assert result.ok, result.error
	assert result.value.display() == '3:4'
}

fn test_runtime_var_declaration_accepts_comma_list_seed() {
	result := run('function f() { var a, b = 2, c; a = 1; c = 3; return a + b + c; } f();',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '6'
}

fn test_runtime_assigns_nested_function_prototype_member_seed() {
	result := run('function F() {} F.prototype.label = "ok"; F.prototype.label + ":" + Object.keys(F).length;',
		empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == 'ok:0'
}

fn test_runtime_calls_user_function() {
	result := run('function add(a, b) { return a + b; } add(2, 3);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_function_has_local_params() {
	result := run('let x = 1; function f(x) { return x + 1; } f(4);', empty_dom(), strict_policy())
	assert result.ok
	assert result.value.display() == '5'
}

fn test_runtime_function_can_touch_dom() {
	result := run('function set(t) { document.title = t; } set("Hi");', empty_dom(),
		strict_policy())
	assert result.ok
	assert result.ops.len == 1
	assert result.ops[0].value == 'Hi'
}
