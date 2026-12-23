///|
pub type Sexp = @lisp.Sexp

///|
pub type Code = Sexp

///|
pub type Ainput = Unit

///|
pub type Foutput = Sexp

///|
priv enum Value {
  Nil
  Symbol(String)
  Cons(Value, Value)
  Primitive(String)
  Closure(Sexp, Array[(String, Value)])
}

///|
fn quote(s : Sexp) -> Value {
  match s {
    Nil => Nil
    Symbol(n) => Symbol(n)
    Cons(a, b) => Cons(quote(a), quote(b))
  }
}

///|
fn display(v : Value) -> Sexp {
  match v {
    Nil => Nil
    Symbol(n) => Symbol(n)
    Cons(a, b) => Cons(display(a), display(b))
    Primitive(name) => Symbol("#<primitive " + name + ">")
    Closure(_, _) => Symbol("#<closure>")
  }
}

///|
priv enum Frame {
  Operator(Array[Sexp], Array[(String, Value)])
  Argument(Value, Array[Value], Array[Sexp], Array[(String, Value)])
  Branch(Sexp, Array[(Sexp, Sexp)], Array[(String, Value)])
}

///|
priv enum Control {
  Eval(Sexp, Array[(String, Value)])
  Return(Value, Array[(String, Value)])
  Apply(Value, Array[Value], Array[(String, Value)])
}

///|
struct State {
  code : Sexp
  control : Control
  kont : Array[Frame]
}

///|
let primitives : Array[String] = ["atom", "eq", "cons", "car", "cdr"]

///|
fn make(code : Code, _input : Ainput) -> State {
  let env = primitives.map(n => (n, Primitive(n)))
  { code, control: Eval(code, env), kont: [], }
}

///|
fn binder(s : Sexp) -> String raise @utils.Fault {
  match s {
    Symbol(n) if n != "t" => n
    _ => @utils.error("Expected a variable name (not nil or t)")
  }
}

///|
fn lambda(s : Sexp) -> (Array[String], Sexp) raise @utils.Fault {
  match s {
    Cons(Symbol("lambda"), Cons(params, Cons(body, Nil))) => {
      let names = @lisp.elements(params).map(binder)
      let seen : Map[String, Bool] = Map([])
      for name in names {
        @utils.require(!seen.contains(name), "Duplicate parameter: " + name)
        seen[name] = true
      }
      (names, body)
    }
    _ => @utils.error("Expected (lambda (parameters ...) body)")
  }
}

///|
fn labelled(s : Sexp) -> (String, Array[String], Sexp) raise @utils.Fault {
  match s {
    Cons(Symbol("label"), Cons(name, Cons(f, Nil))) => {
      let name = binder(name)
      let (params, body) = lambda(f)
      (name, params, body)
    }
    _ => @utils.error("Expected (label name (lambda (parameters ...) body))")
  }
}

///|
fn push(frame : Frame, kont : Array[Frame]) -> Array[Frame] {
  let result = [frame]
  result.append(kont)
  result
}

///|
fn branch(
  env : Array[(String, Value)],
  kont : Array[Frame],
  choices : Array[(Sexp, Sexp)],
) -> (Control, Array[Frame]) {
  if choices.is_empty() {
    (Return(Nil, env), kont)
  } else {
    (
      Eval(choices[0].0, env),
      push(Branch(choices[0].1, choices[1:].to_owned(), env), kont),
    )
  }
}

///|
fn arguments(
  f : Value,
  args : Array[Sexp],
  env : Array[(String, Value)],
  kont : Array[Frame],
) -> (Control, Array[Frame]) {
  if args.is_empty() {
    (Apply(f, [], env), kont)
  } else {
    (Eval(args[0], env), push(Argument(f, [], args[1:].to_owned(), env), kont))
  }
}

///|
fn truth(b : Bool) -> Value {
  if b {
    Symbol("t")
  } else {
    Nil
  }
}

///|
fn apply(
  f : Value,
  args : Array[Value],
  env : Array[(String, Value)],
) -> Control raise @utils.Fault {
  fn bind(
    names : Array[String],
    body : Sexp,
    env : Array[(String, Value)],
  ) -> Control raise @utils.Fault {
    @utils.require(
      names.length() == args.length(),
      "Wrong number of arguments to lambda",
    )
    let e = names.mapi((i, n) => (n, args[i]))
    e.append(env)
    Eval(body, e)
  }
  match f {
    Primitive(name) if primitives.contains(name) => {
      @utils.require(
        args.length() == (if name == "eq" || name == "cons" { 2 } else { 1 }),
        "Wrong number of arguments to " + name,
      )
      match name {
        "atom" =>
          Return(
            truth(
              match args[0] {
                Cons(_, _) => false
                _ => true
              },
            ),
            env,
          )
        "eq" =>
          Return(
            truth(
              match (args[0], args[1]) {
                (Nil, Nil) => true
                (Symbol(a), Symbol(b)) => a == b
                _ => false
              },
            ),
            env,
          )
        "cons" => Return(Cons(args[0], args[1]), env)
        "car" | "cdr" =>
          Return(
            match args[0] {
              Nil => Nil
              Cons(a, b) => if name == "car" { a } else { b }
              _ => @utils.error("car/cdr expects a pair or nil")
            },
            env,
          )
        _ => @utils.error("Unknown primitive")
      }
    }
    Closure(expression, captured) =>
      match expression {
        Cons(Symbol("lambda"), _) => {
          let (names, body) = lambda(expression)
          bind(names, body, captured)
        }
        Cons(Symbol("label"), _) => {
          let (name, names, body) = labelled(expression)
          // Install self on application to keep the captured environment acyclic.
          let e = [(name, f)]
          e.append(captured)
          bind(names, body, e)
        }
        _ => @utils.error("Not a function: " + @lisp.print(display(f)))
      }
    _ => @utils.error("Not a function: " + @lisp.print(display(f)))
  }
}

///|
fn transition(s : State) -> (Control, Array[Frame]) raise @utils.Fault {
  match s.control {
    Eval(Nil | Symbol("t") as v, env) => (Return(quote(v), env), s.kont)
    Eval(Symbol(name), env) => {
      for pair in env {
        if pair.0 == name {
          return (Return(pair.1, env), s.kont)
        }
      }
      @utils.error("Unbound symbol: " + name)
    }
    Eval(Cons(op, operands) as expression, env) => {
      let args = @lisp.elements(operands)
      match op {
        Symbol("quote") => {
          @utils.require(args.length() == 1, "quote expects one argument")
          (Return(quote(args[0]), env), s.kont)
        }
        Symbol("lambda") => {
          ignore(lambda(expression))
          (Return(Closure(expression, env), env), s.kont)
        }
        Symbol("label") => {
          ignore(labelled(expression))
          (Return(Closure(expression, env), env), s.kont)
        }
        Symbol("cond") =>
          branch(
            env,
            s.kont,
            args.map(a => {
              let xs = @lisp.elements(a)
              @utils.require(
                xs.length() == 2,
                "Each cond clause must be (test body)",
              )
              (xs[0], xs[1])
            }),
          )
        _ => (Eval(op, env), push(Operator(args, env), s.kont))
      }
    }
    Apply(f, args, env) => (apply(f, args, env), s.kont)
    Return(value, _) => {
      @utils.require(!s.kont.is_empty(), "Evaluation already finished")
      let kont = s.kont[1:].to_owned()
      match s.kont[0] {
        Operator(args, env) => arguments(value, args, env, kont)
        Argument(f, done_rev, rest, env) => {
          let values = [value]
          values.append(done_rev)
          if rest.is_empty() {
            values.rev_in_place()
            (Apply(f, values, env), kont)
          } else {
            (
              Eval(rest[0], env),
              push(Argument(f, values, rest[1:].to_owned(), env), kont),
            )
          }
        }
        Branch(body, rest, env) =>
          if value is Nil {
            branch(env, kont, rest)
          } else {
            (Eval(body, env), kont)
          }
      }
    }
  }
}

///|
fn step(
  s : State,
  _input : @utils.Nat,
) -> @definition.Transition[State, Sexp] raise @utils.Fault {
  match s.control {
    Return(v, _) if s.kont.is_empty() => @definition.Halt(display(v))
    _ => {
      let (control, kont) = transition(s)
      @definition.Continue({ ..s, control, kont, })
    }
  }
}

///|
pub fn model() -> @definition.Model[Code, Ainput, Foutput, State] {
  @definition.Model(make=(code, input) => make(code, input), step~)
}
