///|
pub impl @definition.Text for Net with fn parse(text) {
  parse(text)
}

///|
pub impl @definition.Text for Net with fn print(value) {
  print(value)
}

///|
pub type Code = Net

///|
pub type Ainput = Unit

///|
pub type Foutput = Net

///|
pub impl @definition.Snapshot for State with fn encode(value) {
  encode(value)
}

///|
pub impl @definition.Snapshot for State with fn decode(value) {
  decode(value)
}

///|
pub impl @definition.Render for State with fn render(value) {
  render(value)
}
