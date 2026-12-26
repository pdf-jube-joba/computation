///|
pub struct Environment {
  vars : Array[(String, @utils.Nat)]
}

///|
pub impl @definition.Text for Environment with fn parse(text) {
  { vars: @utils.env_sorted(@utils.parse_env(text, @utils.nat)), }
}

///|
pub impl @definition.Text for Environment with fn print(env) {
  @utils.print_env(env.vars, n => n.to_string())
}

///|
fn Environment::get(self : Environment, name : String) -> @utils.Nat {
  @utils.env_get(self.vars, name).unwrap_or(@utils.zero())
}

///|
fn Environment::put(
  self : Environment,
  name : String,
  value : @utils.Nat,
) -> Environment {
  { vars: @utils.env_sorted(@utils.env_set(self.vars, name, value)), }
}

///|
struct Frame {
  pc : Int32
  locals : Environment
}

///|
pub struct State {
  code : Program
  active : Int32
  frames : Array[Frame]
  globals : Environment
}

///|
fn make(code : Program, input : Environment) -> State {
  let empty : Environment = { vars: [], }
  let frames : Array[Frame] = code.tasks.mapi((i, _) => {
    pc: 0,
    locals: if i == code.entry {
      input
    } else {
      empty
    },
  })
  { code, active: code.entry, frames, globals: empty, }
}

///|
fn step(
  s : State,
) -> @definition.Transition[State, Environment] raise @utils.Fault {
  let task = s.code.tasks[s.active]
  let frame = s.frames[s.active]
  if frame.pc == task.body.length() {
    @utils.require(
      s.active == s.code.entry,
      "non-entry task terminated: " + task.name,
    )
    return @definition.Halt(frame.locals)
  }
  let mut pc = frame.pc + 1
  let mut active = s.active
  let mut locals = frame.locals
  let mut globals = s.globals
  match task.body[frame.pc] {
    Assign(n, a) => locals = locals.put(n, eval_a(locals, globals, a))
    Set(n, a) => globals = globals.put(n, eval_a(locals, globals, a))
    Nop | EndIf => ()
    Else(after) => pc = after
    If(b, after) | While(b, after) =>
      if !eval_b(locals, globals, b) {
        pc = after
      }
    Back(start) => pc = start
    Resume(name) => active = task_id(s.code.tasks, name)
    Yield => active = s.code.entry
  }
  let frames = s.frames.copy()
  frames[s.active] = { pc, locals, }
  @definition.Continue({ ..s, active, frames, globals, })
}

///|
pub type Code = Program

///|
pub type Ainput = Environment

///|
pub type Foutput = Environment

///|
pub fn model() -> @definition.Model[Code, Ainput, Foutput, State] {
  @definition.Model(make=(code, input) => make(code, input), step=s => step(s))
}
