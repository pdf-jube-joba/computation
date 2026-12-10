///|
pub(all) struct Inputs {
  values : Array[@utils.Nat]
}

///|
pub(all) struct StatementCode {
  expression : Expr
}

///|
pub impl @definition.Text for Expr with fn parse(text) {
  parse(text)
}

///|
pub impl @definition.Text for Expr with fn print(value) {
  print(value)
}

///|
pub impl @definition.Text for StatementCode with fn parse(text) {
  { expression: parse(text, statements=true), }
}

///|
pub impl @definition.Text for StatementCode with fn print(value) {
  print(value.expression)
}

///|
pub impl @definition.Text for Inputs with fn parse(text) {
  { values: inputs(text), }
}

///|
pub impl @definition.Text for Inputs with fn print(value) {
  "(" + @utils.join(value.values.map(n => n.to_string()), ", ") + ")"
}

///|
pub(all) enum Output {
  Silent
  Printed(@utils.Nat)
}

///|
pub fn record_print(
  history : Array[@utils.Nat],
  output : Output,
) -> Array[@utils.Nat] {
  match output {
    Silent => history
    Printed(n) => [..history, n]
  }
}

///|
pub fn print_history_json(history : Array[@utils.Nat]) -> Json {
  @utils.jarray(history.map(n => @utils.jstr(n.to_string())))
}

///|
pub fn render_print_history(history : Array[@utils.Nat]) -> @definition.Block {
  @definition.titled(
    "printed",
    @utils.join(history.map(n => n.to_string()), "\n"),
  )
}
