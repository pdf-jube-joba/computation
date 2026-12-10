///|
pub fn compiler() -> @definition.Compiler[
  @s.Expr,
  @s.Inputs,
  @utils.Nat,
  @s.Expr,
  @s.Inputs,
  @utils.Nat,
] {
  @definition.Compiler(
    compile_code=code => code,
    encode_ainput=input => input,
    encode_rinput=input => input,
    decode_foutput=output => output,
  )
}
