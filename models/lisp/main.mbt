///|
#derive(Eq)
pub(all) enum Sexp {
  Nil
  Symbol(String)
  Cons(Sexp, Sexp)
}

///|
pub fn list(xs : Array[Sexp], tail~ : Sexp = Nil) -> Sexp {
  let mut s = tail
  for i = xs.length() - 1; i >= 0; i = i - 1 {
    s = Cons(xs[i], s)
  }
  s
}

///|
pub fn elements(s : Sexp) -> Array[Sexp] raise @utils.Fault {
  let xs = []
  for value = s {
    match value {
      Nil => break
      Cons(a, b) => {
        xs.push(a)
        continue b
      }
      _ => @utils.error("Expected a proper list")
    }
  }
  xs
}

///|
pub fn print(s : Sexp) -> String {
  match s {
    Nil => "nil"
    Symbol(s) => s
    Cons(a, b) => {
      let mut text = "(" + print(a)
      for tail = b {
        match tail {
          Nil => break
          Cons(a, b) => {
            text += " " + print(a)
            continue b
          }
          b => {
            text += " . " + print(b)
            break
          }
        }
      }
      text + ")"
    }
  }
}

///|
priv struct Reader {
  chars : Array[Char]
  mut pos : Int32
}

///|
fn delimiter(c : Char) -> Bool {
  c == ' ' ||
  c == '\t' ||
  c == '\r' ||
  c == '\n' ||
  c == '(' ||
  c == ')' ||
  c == '\'' ||
  c == ';'
}

///|
fn Reader::skip(self : Reader) -> Unit {
  while self.pos < self.chars.length() {
    let c = self.chars[self.pos]
    if c == ' ' || c == '\t' || c == '\r' || c == '\n' {
      self.pos += 1
    } else if c == ';' {
      while self.pos < self.chars.length() && self.chars[self.pos] != '\n' {
        self.pos += 1
      }
    } else {
      break
    }
  }
}

///|
fn Reader::dot(self : Reader) -> Bool {
  self.pos < self.chars.length() &&
  self.chars[self.pos] == '.' &&
  (self.pos + 1 == self.chars.length() || delimiter(self.chars[self.pos + 1]))
}

///|
fn Reader::read(self : Reader) -> Sexp raise @utils.Fault {
  self.skip()
  @utils.require(self.pos < self.chars.length(), "Expected an S-expression")
  let c = self.chars[self.pos]
  self.pos += 1
  if c == '\'' {
    return list([Symbol("quote"), self.read()])
  }
  if c == '(' {
    let items = []
    while true {
      self.skip()
      @utils.require(self.pos < self.chars.length(), "Unclosed list")
      if self.chars[self.pos] == ')' {
        self.pos += 1
        return list(items)
      }
      if self.dot() {
        @utils.require(!items.is_empty(), "Dot requires a preceding element")
        self.pos += 1
        let tail = self.read()
        self.skip()
        @utils.require(
          self.pos < self.chars.length() && self.chars[self.pos] == ')',
          "Expected ')' after dotted tail",
        )
        self.pos += 1
        return list(items, tail~)
      }
      items.push(self.read())
    }
  }
  @utils.require(c != ')', "Unexpected ')'")
  self.pos -= 1
  @utils.require(!self.dot(), "Unexpected dot")
  let start = self.pos
  while self.pos < self.chars.length() && !delimiter(self.chars[self.pos]) {
    self.pos += 1
  }
  let name = String::from_array(self.chars[start:self.pos])
  if name == "nil" {
    Nil
  } else {
    Symbol(name)
  }
}

///|
fn parse(text : String) -> Sexp raise @utils.Fault {
  let r = { chars: text.to_array(), pos: 0, }
  let s = r.read()
  r.skip()
  @utils.require(r.pos == r.chars.length(), "Expected one S-expression")
  s
}

///|
pub fn encode(s : Sexp) -> Json {
  match s {
    Nil => @utils.tag("Nil", [])
    Symbol(n) => @utils.tag("Symbol", [@utils.jstr(n)])
    Cons(a, b) => @utils.tag("Cons", [encode(a), encode(b)])
  }
}

///|
pub fn decode(j : Json) -> Sexp raise @utils.Fault {
  match @utils.tag_name(j) {
    "Nil" => Nil
    "Symbol" => Symbol(@utils.string(@utils.tag_arg(j, 0)))
    "Cons" => Cons(decode(@utils.tag_arg(j, 0)), decode(@utils.tag_arg(j, 1)))
    _ => @utils.error("Invalid S-expression")
  }
}

///|
pub impl @definition.Text for Sexp with fn parse(text) {
  parse(text)
}

///|
pub impl @definition.Text for Sexp with fn print(value) {
  print(value)
}
