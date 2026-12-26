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
  Jump(String)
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
) -> Unit raise @utils.Fault {
  while !p.eof() {
    if p.eat_keyword("while") {
      let cond = bexp(p)
      let start = body.length()
      body.push(While(cond, 0))
      read_body(p.group('{'), body)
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
      read_body(p.group('{'), body)
      p.expect_keyword("else")
      let split = body.length()
      body.push(Else(0))
      body[start] = If(cond, body.length())
      read_body(p.group('{'), body)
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
    } else if p.eat_keyword("jump") {
      Jump(p.ident())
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
  while p.eat_keyword("task") {
    let name = p.ident()
    let body = []
    read_body(p.group('{'), body)
    tasks.push({ name, body, })
  }
  @utils.unique(tasks.map(t => t.name), "duplicate task: ")
  let entry = task_id(tasks, p.ident())
  p.finish()
  for task in tasks {
    for stmt in task.body {
      if stmt is Jump(name) {
        ignore(task_id(tasks, name))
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
    Jump(n) => "\\jump " + n + ";"
  }
}

///|
pub impl @definition.Text for Program with fn print(code) {
  let lines = code.tasks.map(t => {
    "\\task " +
    t.name +
    " { " +
    @utils.join(t.body.map(instruction_text), " ") +
    " }"
  })
  lines.push(code.tasks[code.entry].name)
  @utils.join(lines, "\n")
}
