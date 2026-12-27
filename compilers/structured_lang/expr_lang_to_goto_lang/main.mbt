///|
fn address(index : Int) -> @utils.Nat {
  @utils.nint(index.reinterpret_as_uint())
}

///|
fn emit(stmt : @s.Stmt, code : Array[@g.Command]) -> Unit {
  match stmt {
    @s.Nop => code.push(@g.Goto(address(code.length() + 1)))
    @s.Assign(name, value) => code.push(@g.Assign(name, value))
    @s.Seq(left, right) => {
      emit(left, code)
      emit(right, code)
    }
    @s.If(cond, body) => branch(cond, body, code, loop_back=false)
    @s.While(cond, body) => branch(cond, body, code, loop_back=true)
  }
}

///|
fn branch(
  cond : @s.Bexp,
  body : @s.Stmt,
  code : Array[@g.Command],
  loop_back~ : Bool,
) -> Unit {
  let head = code.length()
  // Reserve the guard until the first address after the entire body is known.
  code.push(@g.Goto(@utils.zero()))
  emit(body, code)
  if loop_back {
    code.push(@g.Goto(address(head)))
  }
  code[head] = @g.If(@s.Not(cond), address(code.length()))
}

///|
pub fn compiler() -> @definition.Compiler[
  @s.Code,
  @s.Environment,
  @s.Environment,
  @g.Code,
  @s.Environment,
  @s.Environment,
] {
  @definition.Compiler(
    compile_code=source => {
      let commands = []
      emit(source, commands)
      @g.Code::{ commands, }
    },
    encode_ainput=input => input,
    decode_foutput=output => output,
  )
}
