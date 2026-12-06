///|
pub(all) enum Command {
  Assign(String, @expr.Aexp)
  If(@expr.Bexp, @utils.Nat)
  Goto(@utils.Nat)
}

///|
pub(all) struct Code {
  commands : Array[Command]
}

///|
struct State {
  code : Code
  pc : @utils.Nat
  env : @expr.Environment
}

///|
fn parse_code(text : String) -> Code raise @utils.Fault {
  let p = @utils.create(text)
  let commands = []
  while !p.eof() {
    let command = if p.eat_keyword("if") {
      let condition = @expr.parse_bexp(p)
      p.expect_keyword("goto")
      If(condition, p.natural())
    } else if p.eat_keyword("goto") {
      Goto(p.natural())
    } else {
      let name = p.ident()
      p.expect_text(":=")
      Assign(name, @expr.parse_aexp(p))
    }
    commands.push(command)
    if !p.eof() {
      p.expect(';')
    }
  }
  { commands, }
}

///|
fn print_command(command : Command) -> String {
  match command {
    Assign(name, value) => name + " := " + @expr.aexp_text(value)
    If(condition, target) =>
      "\\if " + @expr.bexp_text(condition) + " \\goto " + target.to_string()
    Goto(target) => "\\goto " + target.to_string()
  }
}

///|
fn next_command(s : State) -> Command? {
  let length = @utils.nint(s.code.commands.length().reinterpret_as_uint())
  if s.pc < length {
    Some(s.code.commands[s.pc.to_int()])
  } else {
    None
  }
}

///|
fn step(
  s : State,
  _input : Unit,
) -> @definition.Transition[State, Unit, @expr.Environment] {
  match next_command(s) {
    None => @definition.Halt(s.env)
    Some(Assign(name, value)) => {
      let value = @expr.eval_aexp(value, s.env.values)
      let env = @expr.Environment::{
        values: @utils.env_set(s.env.values, name, value),
      }
      @definition.Continue({ ..s, env, pc: s.pc + @utils.one(), }, ())
    }
    Some(If(condition, target)) => {
      let pc = if @expr.eval_bexp(condition, s.env.values) {
        target
      } else {
        s.pc + @utils.one()
      }
      @definition.Continue({ ..s, pc, }, ())
    }
    Some(Goto(target)) => @definition.Continue({ ..s, pc: target, }, ())
  }
}

///|
pub fn model() -> @definition.Model[
  Code,
  @expr.Environment,
  Unit,
  Unit,
  @expr.Environment,
  State,
] {
  @definition.Model(make=(code, env) => { code, pc: @utils.zero(), env, }, step=(
    state,
    input,
  ) => step(state, input))
}
