///|
pub impl @definition.Text for Circuit with fn parse(text) {
  parse_code(text)
}

///|
pub type Code = Circuit

///|
struct Signals {
  values : Signal
}

///|
pub type Ainput = Signals

///|
pub type Foutput = Signals

///|
pub impl @definition.Text for Signals with fn parse(text) {
  { values: read_signal(text), }
}

///|
pub impl @definition.Text for Signals with fn print(value) {
  signal_text(value.values)
}

///|
pub impl @definition.Snapshot for State with fn encode(value) {
  @utils.object([
    ("circuit", json_circuit(value.circuit)),
    ("initial_input", @utils.jstr(signal_text(value.initial_input))),
  ])
}

///|
pub impl @definition.Snapshot for State with fn decode(value) {
  match value {
    Array(_) => make(decode(value), { values: [], })
    _ =>
      make(decode(@utils.field(value, "circuit")), {
        values: read_signal(@utils.string(@utils.field(value, "initial_input"))),
      })
  }
}

///|
pub impl @definition.Render for State with fn render(value) {
  render(value.circuit)
}

///|
pub impl @definition.Text for Circuit with fn print(value) {
  json_circuit(value).stringify()
}
