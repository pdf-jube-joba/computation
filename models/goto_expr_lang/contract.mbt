///|
pub impl @definition.Text for Code with fn parse(text) {
  parse_code(text)
}

///|
pub impl @definition.Text for Code with fn print(value) {
  @utils.join(value.commands.map(print_command), ";\n")
}

///|
pub impl @definition.Snapshot for State with fn encode(s) {
  @utils.object([
    ("code", @utils.jstr(@definition.Text::print(s.code))),
    ("pc", @utils.jstr(s.pc.to_string())),
    ("env", @utils.env_json(s.env.values, n => @utils.jstr(n.to_string()))),
  ])
}

///|
pub impl @definition.Snapshot for State with fn decode(value) {
  {
    code: @definition.Text::parse(@utils.string(@utils.field(value, "code"))),
    pc: @utils.json_nat(@utils.field(value, "pc")),
    env: @expr.Environment::{
      values: @utils.decode_env(@utils.field(value, "env"), @utils.json_nat),
    },
  }
}

///|
pub impl @definition.Render for State with fn render(s) {
  let next = match next_command(s) {
    Some(command) => print_command(command)
    None => "halt"
  }
  [
    @definition.text_table("status", ["field", "value"], [
      ["pc", s.pc.to_string()],
      ["next", next],
    ]),
    @definition.text_table(
      "env",
      ["var", "value"],
      s.env.values.map(pair => [pair.0, pair.1.to_string()]),
    ),
  ]
}
