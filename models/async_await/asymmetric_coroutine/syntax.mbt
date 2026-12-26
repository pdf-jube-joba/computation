///|
priv enum Instruction {
  Assign(String, Aexp)
  Set(String, Aexp)
  Nop
  If(Bexp, Int32)
  Else(Int32)
  EndIf
  While(Bexp, Int32)
  Back(Int32)
  Resume(String)
  Yield
}

///|
struct Task {
  name : String
  body : Array[Instruction]
}

///|
pub struct Program {
  tasks : Array[Task]
  entry : Int32
}

///|
fn read_body(
  p : @utils.Parser,
  body : Array[Instruction],
  main : Bool,
) -> Unit raise @utils.Fault {
  while !p.eof() {
    if p.eat_keyword("while") {
      let cond = bexp(p)
      let start = body.length()
      body.push(While(cond, 0))
      read_body(p.group('{'), body, main)
      body.push(Back(start))
      body[start] = While(cond, body.length())
      ignore(p.eat(';'))
      continue
    }
    if p.eat_keyword("if") {
      let cond = bexp(p)
      p.expect_keyword("then")
      let start = body.length()
      body.push(If(cond, 0))
      read_body(p.group('{'), body, main)
      p.expect_keyword("else")
      let split = body.length()
      body.push(Else(0))
      body[start] = If(cond, body.length())
      read_body(p.group('{'), body, main)
      body.push(EndIf)
      body[split] = Else(body.length())
      ignore(p.eat(';'))
      continue
    }
    let stmt = if p.eat_keyword("nop") {
      Nop
    } else if p.eat_keyword("set") {
      let name = p.ident()
      p.expect_text("<-")
      Set(name, aexp(p))
    } else if main && p.eat_keyword("resume") {
      Resume(p.ident())
    } else if !main && p.eat_keyword("yield") {
      Yield
    } else {
      let name = p.ident()
      p.expect('=')
      Assign(name, aexp(p))
    }
    body.push(stmt)
    if !p.eof() {
      p.expect(';')
    }
  }
}

///|
fn task_id(tasks : Array[Task], name : String) -> Int32 raise @utils.Fault {
  for i, t in tasks {
    if t.name == name {
      return i
    }
  }
  @utils.error("unknown task: " + name)
}

///|
pub impl @definition.Text for Program with fn parse(text) {
  let p = @utils.create(text)
  let tasks : Array[Task] = []
  let mut entry = -1
  while true {
    let main = p.eat_keyword("main")
    if main {
      @utils.require(entry < 0, "duplicate main")
      entry = tasks.length()
    } else if !p.eat_keyword("task") {
      break
    }
    let name = p.ident()
    let body = []
    read_body(p.group('{'), body, main)
    tasks.push({ name, body, })
  }
  @utils.unique(tasks.map(t => t.name), "duplicate task: ")
  @utils.require(entry >= 0, "missing main")
  p.finish()
  for task in tasks {
    for stmt in task.body {
      if stmt is Resume(name) {
        let target = task_id(tasks, name)
        @utils.require(target != entry, "cannot resume main")
      }
    }
  }
  { tasks, entry, }
}

///|
fn instruction_text(stmt : Instruction) -> String {
  match stmt {
    Assign(n, a) => n + " = " + atext(a) + ";"
    Set(n, a) => "\\set " + n + " <- " + atext(a) + ";"
    Nop => "\\nop;"
    If(b, _) => "\\if " + btext(b) + " \\then {"
    Else(_) => "} \\else {"
    EndIf => "}"
    While(b, _) => "\\while " + btext(b) + " {"
    Back(_) => "}"
    Resume(n) => "\\resume " + n + ";"
    Yield => "\\yield;"
  }
}

///|
pub impl @definition.Text for Program with fn print(code) {
  let lines = code.tasks.mapi((i, t) => {
    let prefix = if i == code.entry { "\\main " } else { "\\task " }
    prefix +
    t.name +
    " { " +
    @utils.join(t.body.map(instruction_text), " ") +
    " }"
  })
  @utils.join(lines, "\n")
}
