///|
priv enum Binop {
  Add
  Sub
  Mul
}

///|
priv enum Aexp {
  Var(String)
  Get(String)
  Imm(@utils.Nat)
  Bin(Aexp, Binop, Aexp)
}

///|
priv enum Relop {
  Eq
  Ne
  Lt
}

///|
priv enum Bexp {
  Not(Bexp)
  Rel(Aexp, Relop, Aexp)
  And(Bexp, Bexp)
  Or(Bexp, Bexp)
}

///|
fn a_atom(p : @utils.Parser) -> Aexp raise @utils.Fault {
  match p.peek() {
    @utils.Keyword("get") => {
      ignore(p.bump())
      Get(p.ident())
    }
    @utils.Number(_) => Imm(p.natural())
    @utils.Ident(_) => Var(p.ident())
    @utils.Symbol('(') => {
      let g = p.group('(')
      let a = aexp(g)
      g.finish()
      a
    }
    _ => p.error("Unexpected token in arithmetic expression")
  }
}

///|
fn aexp(p : @utils.Parser, min_prec~ : Int32 = 0) -> Aexp raise @utils.Fault {
  let mut a = a_atom(p)
  while true {
    let op = match p.peek() {
      @utils.Symbol('+') => Some((Add, 1))
      @utils.Symbol('-') => Some((Sub, 1))
      @utils.Symbol('*') => Some((Mul, 3))
      _ => None
    }
    match op {
      Some((o, prec)) if prec >= min_prec => {
        ignore(p.bump())
        a = Bin(a, o, aexp(p, min_prec=prec + 1))
      }
      _ => break
    }
  }
  a
}

///|
fn b_atom(p : @utils.Parser) -> Bexp raise @utils.Fault {
  if p.eat('!') {
    return Not(b_atom(p))
  }
  if p.peek() == @utils.Symbol('(') {
    let pos = p.position()
    try {
      let g = p.group('(')
      let b = bexp(g)
      g.finish()
      return b
    } catch {
      _ => p.rewind(pos)
    }
  }
  let a = aexp(p)
  let o = if p.eat_text("==") {
    Eq
  } else if p.eat_text("!=") {
    Ne
  } else {
    p.expect('<')
    Lt
  }
  Rel(a, o, aexp(p))
}

///|
fn b_and(p : @utils.Parser) -> Bexp raise @utils.Fault {
  let mut b = b_atom(p)
  while p.eat_text("&&") {
    b = And(b, b_atom(p))
  }
  b
}

///|
fn bexp(p : @utils.Parser) -> Bexp raise @utils.Fault {
  let mut b = b_and(p)
  while p.eat_text("||") {
    b = Or(b, b_and(p))
  }
  b
}

///|
fn atext(a : Aexp) -> String {
  match a {
    Var(n) => n
    Get(n) => "\\get " + n
    Imm(n) => n.to_string()
    Bin(a, o, b) =>
      "(" +
      atext(a) +
      " " +
      (match o {
        Add => "+"
        Sub => "-"
        Mul => "*"
      }) +
      " " +
      atext(b) +
      ")"
  }
}

///|
fn btext(b : Bexp) -> String {
  match b {
    Not(b) => "!" + btext(b)
    Rel(a, o, b) =>
      atext(a) +
      " " +
      (match o {
        Eq => "=="
        Ne => "!="
        Lt => "<"
      }) +
      " " +
      atext(b)
    And(a, b) => "(" + btext(a) + " && " + btext(b) + ")"
    Or(a, b) => "(" + btext(a) + " || " + btext(b) + ")"
  }
}

///|
fn eval_a(locals : Environment, globals : Environment, a : Aexp) -> @utils.Nat {
  match a {
    Var(n) => locals.get(n)
    Get(n) => globals.get(n)
    Imm(n) => n
    Bin(a, op, b) => {
      let x = eval_a(locals, globals, a)
      let y = eval_a(locals, globals, b)
      match op {
        Add => x + y
        Sub => @utils.sub(x, y)
        Mul => x * y
      }
    }
  }
}

///|
fn eval_b(locals : Environment, globals : Environment, b : Bexp) -> Bool {
  match b {
    Not(b) => !eval_b(locals, globals, b)
    And(a, b) => eval_b(locals, globals, a) && eval_b(locals, globals, b)
    Or(a, b) => eval_b(locals, globals, a) || eval_b(locals, globals, b)
    Rel(a, op, b) => {
      let x = eval_a(locals, globals, a)
      let y = eval_a(locals, globals, b)
      match op {
        Eq => x == y
        Ne => x != y
        Lt => x < y
      }
    }
  }
}
