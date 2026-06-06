module veloscript_core

pub enum ExprKind {
	empty
	literal
	template
	tagged_template
	regexp
	identifier
	group
	member
	optional_member
	index
	optional_index
	call
	optional_call
	new_expr
	class_expr
	spread
	object
	array
	assignment
	unary
	yield_expr
	binary
	conditional
}

pub enum StmtKind {
	expr
	assign
	var_decl
	destructuring_decl
	if_stmt
	while_stmt
	with_stmt
	for_stmt
	for_each_stmt
	do_while_stmt
	switch_stmt
	return_stmt
	yield_stmt
	break_stmt
	continue_stmt
	throw_stmt
	try_stmt
	func_decl
	class_decl
	block
}

pub struct Expr {
pub:
	kind      ExprKind
	value     string
	name      string
	left      int = -1
	right     int = -1
	args      []Expr
	keys      []string
	key_exprs []Expr
	body      []Stmt
	params    []string
	defaults  []Expr
	rest      string
	methods   []ClassMethod
	fields    []ClassField
	post      []Stmt
	source    string
}

pub struct SwitchCase {
pub:
	test       Expr
	body       []Stmt
	is_default bool
}

pub struct ClassMethod {
pub:
	name      string
	name_expr Expr
	is_static bool
	mode      string
	accessor  string
	body      []Stmt
	params    []string
	defaults  []Expr
	rest      string
	source    string
}

pub struct ClassField {
pub:
	name      string
	name_expr Expr
	is_static bool
	value     Expr
}

pub struct ModuleImportSpec {
pub:
	imported string
	local    string
}

pub struct ModuleExportSpec {
pub:
	local    string
	exported string
	source   string
}

pub struct Stmt {
pub:
	kind      StmtKind
	name      string
	mode      string
	declare   bool
	target    Expr
	value     Expr
	body      []Stmt
	else_body []Stmt
	init      []Stmt
	post      []Stmt
	params    []string
	defaults  []Expr
	rest      string
	cases     []SwitchCase
	methods   []ClassMethod
	fields    []ClassField
	imports   []ModuleImportSpec
	exports   []ModuleExportSpec
	export_as string
	source    string
}

pub struct Program {
pub:
	stmts []Stmt
}

struct ParamList {
	names    []string
	defaults []Expr
	rest     string
	prologue []Stmt
}

pub fn literal(value string) Expr {
	return Expr{
		kind:  .literal
		value: value
	}
}

pub fn identifier(name string) Expr {
	return Expr{
		kind:  .identifier
		value: name
	}
}
