///|
pub fn compiler() -> @definition.Compiler[
  @source.Code,
  @source.Ainput,
  @source.Foutput,
  @target.Code,
  @target.Ainput,
  @target.Foutput,
] {
  @definition.compose(
    @definition.compose(@first.compiler(), @second.compiler()),
    @third.compiler(),
  )
}
