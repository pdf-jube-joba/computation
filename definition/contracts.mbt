///|
pub(open) trait Text {
  fn parse(String) -> Self raise @utils.Fault
  fn print(Self) -> String
}

///|
pub(open) trait Snapshot {
  fn encode(Self) -> Json
  fn decode(Json) -> Self raise @utils.Fault
}

///|
pub(open) trait Render {
  fn render(Self) -> Array[Block]
}

///|
pub(all) enum Transition[S, O] {
  Continue(S)
  Halt(O)
}

///|
pub struct Model[C, I, O, S] {
  make : (C, I) -> S raise @utils.Fault
  // A deterministic action, including halting, counts as one choice.
  choice_count : (S) -> UInt64
  // The caller supplies a zero-based index below choice_count for the same state.
  step : (S, UInt64) -> Transition[S, O] raise @utils.Fault
}

///|
pub struct Compiler[SC, SI, SO, TC, TI, TO] {
  compile_code : (SC) -> TC raise @utils.Fault
  encode_ainput : (SI) -> TI raise @utils.Fault
  decode_foutput : (TO) -> SO raise @utils.Fault
}

///|
// These bounds enforce the construction contract, even though construction calls no trait methods.
#warnings("-53")
pub fn[C : Text, I : Text, O : Text, S : Snapshot + Render] Model::Model(
  make~ : (C, I) -> S raise @utils.Fault,
  step~ : (S) -> Transition[S, O] raise @utils.Fault,
) -> Model[C, I, O, S] {
  { make, choice_count: _ => 1UL, step: (state, _) => step(state), }
}

///|
#warnings("-53")
pub fn[C : Text, I : Text, O : Text, S : Snapshot + Render] Model::with_choices(
  make~ : (C, I) -> S raise @utils.Fault,
  choice_count~ : (S) -> UInt64,
  step~ : (S, UInt64) -> Transition[S, O] raise @utils.Fault,
) -> Model[C, I, O, S] {
  { make, choice_count, step, }
}

///|
#warnings("-53")
pub fn[SC : Text, SI : Text, SO : Text, TC : Text, TI : Text, TO : Text] Compiler::Compiler(
  compile_code~ : (SC) -> TC raise @utils.Fault,
  encode_ainput~ : (SI) -> TI raise @utils.Fault,
  decode_foutput~ : (TO) -> SO raise @utils.Fault,
) -> Compiler[SC, SI, SO, TC, TI, TO] {
  { compile_code, encode_ainput, decode_foutput, }
}

///|
pub fn[
  SC : Text,
  SI : Text,
  SO : Text,
  MC,
  MI,
  MO,
  TC : Text,
  TI : Text,
  TO : Text,
] compose(
  first : Compiler[SC, SI, SO, MC, MI, MO],
  second : Compiler[MC, MI, MO, TC, TI, TO],
) -> Compiler[SC, SI, SO, TC, TI, TO] {
  Compiler(
    compile_code=code => (second.compile_code)((first.compile_code)(code)),
    encode_ainput=input => (second.encode_ainput)((first.encode_ainput)(input)),
    decode_foutput=output => {
      (first.decode_foutput)((second.decode_foutput)(output))
    },
  )
}

///|
pub impl Text for Unit with fn parse(text) {
  @utils.unit_input(text)
}

///|
pub impl Text for Unit with fn print(_) {
  ""
}

///|
pub impl Text for String with fn parse(text) {
  text
}

///|
pub impl Text for String with fn print(text) {
  text
}

///|
pub impl Text for UInt32 with fn parse(text) {
  @utils.unsigned(text)
}

///|
pub impl Text for UInt32 with fn print(value) {
  value.to_string()
}

///|
pub impl Text for @utils.Nat with fn parse(text) {
  @utils.nat(text)
}

///|
pub impl Text for @utils.Nat with fn print(value) {
  value.to_string()
}
