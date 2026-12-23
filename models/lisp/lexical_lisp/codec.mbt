///|
fn vj(s : Value) -> Json {
  match s {
    Primitive(name) => @utils.tag("Primitive", [@utils.jstr(name)])
    Closure(expression, env) =>
      @utils.tag("Closure", [@lisp.encode(expression), ej(env)])
    Nil => @utils.tag("Nil", [])
    Symbol(n) => @utils.tag("Symbol", [@utils.jstr(n)])
    Cons(a, b) => @utils.tag("Cons", [vj(a), vj(b)])
  }
}

///|
fn vd(j : Json) -> Value raise @utils.Fault {
  match @utils.tag_name(j) {
    "Primitive" => Primitive(@utils.string(@utils.tag_arg(j, 0)))
    "Closure" =>
      Closure(@lisp.decode(@utils.tag_arg(j, 0)), ed(@utils.tag_arg(j, 1)))
    "Nil" => Nil
    "Symbol" => Symbol(@utils.string(@utils.tag_arg(j, 0)))
    "Cons" => Cons(vd(@utils.tag_arg(j, 0)), vd(@utils.tag_arg(j, 1)))
    _ => @utils.error("Invalid S-expression")
  }
}

///|
fn ej(env : Array[(String, Value)]) -> Json {
  @utils.jarray(env.map(p => @utils.jarray([@utils.jstr(p.0), vj(p.1)])))
}

///|
fn ed(j : Json) -> Array[(String, Value)] raise @utils.Fault {
  @utils.array(j).map(j => {
    let a = @utils.array(j)
    @utils.require(a.length() == 2, "Invalid environment entry")
    (@utils.string(a[0]), vd(a[1]))
  })
}

///|
fn fj(f : Frame) -> Json {
  match f {
    Operator(args, env) =>
      @utils.tag("Operator", [@utils.jarray(args.map(@lisp.encode)), ej(env)])
    Argument(f, done, rest, env) =>
      @utils.tag("Argument", [
        vj(f),
        @utils.jarray(done.map(vj)),
        @utils.jarray(rest.map(@lisp.encode)),
        ej(env),
      ])
    Branch(b, rest, env) =>
      @utils.tag("Branch", [
        @lisp.encode(b),
        @utils.jarray(
          rest.map(p => @utils.jarray([@lisp.encode(p.0), @lisp.encode(p.1)])),
        ),
        ej(env),
      ])
  }
}

///|
fn fd(j : Json) -> Frame raise @utils.Fault {
  fn a(i : Int32) -> Json raise @utils.Fault {
    @utils.tag_arg(j, i)
  }
  match @utils.tag_name(j) {
    "Operator" => Operator(@utils.array(a(0)).map(@lisp.decode), ed(a(1)))
    "Argument" =>
      Argument(
        vd(a(0)),
        @utils.array(a(1)).map(vd),
        @utils.array(a(2)).map(@lisp.decode),
        ed(a(3)),
      )
    "Branch" =>
      Branch(
        @lisp.decode(a(0)),
        @utils.array(a(1)).map(j => {
          let a = @utils.array(j)
          @utils.require(a.length() == 2, "Invalid branch")
          (@lisp.decode(a[0]), @lisp.decode(a[1]))
        }),
        ed(a(2)),
      )
    _ => @utils.error("Invalid continuation frame")
  }
}

///|
fn cj(c : Control) -> Json {
  match c {
    Eval(s, env) => @utils.tag("Eval", [@lisp.encode(s), ej(env)])
    Return(s, env) => @utils.tag("Return", [vj(s), ej(env)])
    Apply(f, args, env) =>
      @utils.tag("Apply", [vj(f), @utils.jarray(args.map(vj)), ej(env)])
  }
}

///|
fn cd(j : Json) -> Control raise @utils.Fault {
  fn a(i : Int32) -> Json raise @utils.Fault {
    @utils.tag_arg(j, i)
  }
  match @utils.tag_name(j) {
    "Eval" => Eval(@lisp.decode(a(0)), ed(a(1)))
    "Return" => Return(vd(a(0)), ed(a(1)))
    "Apply" => Apply(vd(a(0)), @utils.array(a(1)).map(vd), ed(a(2)))
    _ => @utils.error("Invalid control")
  }
}

///|
fn encode(s : State) -> Json {
  @utils.object([
    ("code", @lisp.encode(s.code)),
    ("control", cj(s.control)),
    ("kont", @utils.jarray(s.kont.map(fj))),
  ])
}

///|
fn decode(j : Json) -> State raise @utils.Fault {
  {
    code: @lisp.decode(@utils.field(j, "code")),
    control: cd(@utils.field(j, "control")),
    kont: @utils.array(@utils.field(j, "kont")).map(fd),
  }
}
