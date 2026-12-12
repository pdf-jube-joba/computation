///|
struct State {
  code : @s.Expr
  expr : @s.Expr
}

///|
fn small(e : @s.Expr) -> @s.Expr raise @utils.Fault {
  match e {
    @s.BinOp(a, o, b) =>
      if !@s.is_value(a) {
        @s.BinOp(small(a), o, b)
      } else if !@s.is_value(b) {
        @s.BinOp(a, o, small(b))
      } else {
        @s.binop(o, a, b)
      }
    @s.UnOp(o, e) =>
      if !@s.is_value(e) {
        @s.UnOp(o, small(e))
      } else {
        @s.unop(o, e)
      }
    @s.App(f, a) =>
      if !@s.is_value(f) {
        @s.App(small(f), a)
      } else if !@s.is_value(a) {
        @s.App(f, small(a))
      } else {
        match f {
          @s.Fun(x, b) => @s.substitute(b, x, a)
          @s.Rec(f, x, b) as r => @s.substitute(@s.substitute(b, f, r), x, a)
          _ =>
            @utils.error(
              "application expects a function value, found " + @s.print(f),
            )
        }
      }
    @s.If(c, t, e) =>
      if !@s.is_value(c) {
        @s.If(small(c), t, e)
      } else {
        match c {
          @s.Bool(b) => if b { t } else { e }
          _ =>
            @utils.error("if expects a boolean condition, found " + @s.print(c))
        }
      }
    @s.Var(x) => @utils.error("unbound variable: " + x)
    @s.Block(_, _) =>
      @utils.error("blocks belong to the expression/statement machine")
    _ => @utils.error("cannot step a value")
  }
}

///|
fn make(code : @s.Expr, input : @s.Inputs) -> State {
  { code, expr: @s.apply_inputs(code, input.values), }
}

///|
fn step(
  s : State,
  _input : @utils.Nat,
) -> @definition.Transition[State, Foutput] raise @utils.Fault {
  if @s.is_value(s.expr) {
    match s.expr {
      @s.Nat(n) => @definition.Halt(n)
      _ => @utils.error("final value is not a natural number")
    }
  } else {
    @definition.Continue({ ..s, expr: small(s.expr), })
  }
}

///|
fn encode(s : State) -> Json {
  @utils.object([("code", @s.expr_json(s.code)), ("expr", @s.expr_json(s.expr))])
}

///|
fn decode(j : Json) -> State raise @utils.Fault {
  {
    code: @s.decode_expr(@utils.field(j, "code")),
    expr: @s.decode_expr(@utils.field(j, "expr")),
  }
}

///|
pub fn model() -> @definition.Model[Code, Ainput, Foutput, State] {
  @definition.Model(make=(code, input) => make(code, input), step=(state, input) => {
    step(state, input)
  })
}
