///|
pub(all) struct Count {
  value : UInt32
}

///|
pub impl @definition.Text for Count with fn parse(text) {
  let count : UInt32 = if text.trim().is_empty() {
    0
  } else {
    @utils.unsigned(text)
  }
  { value: count, }
}

///|
pub impl @definition.Text for Count with fn print(value) {
  value.value.to_string()
}

///|
pub type Code = Count

///|
pub type Ainput = Unit

///|
pub type Foutput = Unit

///|
pub impl @definition.Snapshot for Count with fn encode(value) {
  encode(value.value)
}

///|
pub impl @definition.Snapshot for Count with fn decode(value) {
  { value: decode(value), }
}

///|
pub impl @definition.Render for Count with fn render(value) {
  render(value.value)
}

///|
fn make(code : Count, _input : Unit) -> Count {
  code
}

///|
fn step(
  state : Count,
  index : UInt64,
) -> @definition.Transition[Count, Unit] raise @utils.Fault {
  let count = state.value
  if index == 0UL {
    @utils.require(count < 4294967295U, "Counter overflow")
    let next = count + 1
    if next >= 10 {
      @definition.Halt(())
    } else {
      @definition.Continue({ value: next, })
    }
  } else {
    @utils.require(count > 0, "Count cannot be negative")
    @definition.Continue({ value: count - 1, })
  }
}

///|
fn encode(count : UInt32) -> Json {
  @utils.object([("count", @utils.juint(count))])
}

///|
fn decode(value : Json) -> UInt32 raise @utils.Fault {
  let count = @utils.uint(@utils.field(value, "count"))
  count
}

///|
fn render(count : UInt32) -> Array[@definition.Block] {
  [
    @definition.text_table("status", ["field", "value"], [
      ["count", count.to_string()],
    ]),
  ]
}

///|
pub fn model() -> @definition.Model[Code, Ainput, Foutput, Count] {
  @definition.Model::with_choices(
    make=(code, input) => make(code, input),
    choice_count=_ => 2UL,
    step~,
  )
}
