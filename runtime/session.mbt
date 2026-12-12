///|
pub struct Session {
  make : (String, String) -> Unit raise @utils.Fault
  choice_count : () -> UInt64 raise @utils.Fault
  step : (UInt64) -> String raise @utils.Fault
  snapshot : () -> String raise @utils.Fault
  restore : (String) -> Unit raise @utils.Fault
  render : (String) -> String raise @utils.Fault
}

///|
priv struct ActiveState[S] {
  value : S
  mut count : UInt64?
}

///|
pub fn[
  C : @definition.Text,
  I : @definition.Text,
  O : @definition.Text,
  S : @definition.Snapshot + @definition.Render,
] session(
  model : @definition.Model[C, I, O, S],
) -> Session {
  let state : Ref[ActiveState[S]?] = { val: None, }
  fn current() -> ActiveState[S] raise @utils.Fault {
    match state.val {
      Some(value) => value
      None => @utils.error("No active machine; call make first")
    }
  }
  fn count_choices(active : ActiveState[S]) -> UInt64 raise @utils.Fault {
    match active.count {
      Some(count) => count
      None => {
        let count = (model.choice_count)(active.value)
        @utils.require(count > 0UL, "Expected a positive transition count")
        active.count = Some(count)
        count
      }
    }
  }
  {
    make: (code, input) => {
      let value = (model.make)(
        @definition.Text::parse(code),
        @definition.Text::parse(input),
      )
      state.val = Some({ value, count: None, })
    },
    choice_count: () => count_choices(current()),
    step: index => {
      let before = current()
      let count = count_choices(before)
      @utils.require(
        index < count,
        "Choice index \{index} out of range for \{count} choices",
      )
      match (model.step)(before.value, index) {
        @definition.Continue(next) => {
          let response = @utils.object([("kind", @utils.jstr("continue"))]).stringify()
          state.val = Some({ value: next, count: None, })
          response
        }
        @definition.Halt(output) => {
          let response = @utils.object([
            ("kind", @utils.jstr("halt")),
            ("foutput", @utils.jstr(@definition.Text::print(output))),
          ]).stringify()
          state.val = None
          response
        }
      }
    },
    snapshot: () => @definition.Snapshot::encode(current().value).stringify(),
    restore: text => {
      let value = @definition.Snapshot::decode(@utils.parse_json(text))
      state.val = Some({ value, count: None, })
    },
    render: text => {
      let value : S = @definition.Snapshot::decode(@utils.parse_json(text))
      render_json(@definition.Render::render(value)).stringify()
    },
  }
}

///|
pub(all) struct CompilerSession {
  compile_code : (String) -> String raise @utils.Fault
  encode_ainput : (String) -> String raise @utils.Fault
  decode_foutput : (String) -> String raise @utils.Fault
}

///|
pub fn[
  SC : @definition.Text,
  SI : @definition.Text,
  SO : @definition.Text,
  TC : @definition.Text,
  TI : @definition.Text,
  TO : @definition.Text,
] compiler_session(
  compiler : @definition.Compiler[SC, SI, SO, TC, TI, TO],
) -> CompilerSession {
  {
    compile_code: text => {
      @definition.Text::print(
        (compiler.compile_code)(@definition.Text::parse(text)),
      )
    },
    encode_ainput: text => {
      @definition.Text::print(
        (compiler.encode_ainput)(@definition.Text::parse(text)),
      )
    },
    decode_foutput: text => {
      @definition.Text::print(
        (compiler.decode_foutput)(@definition.Text::parse(text)),
      )
    },
  }
}

///|
pub fn Session::make(
  self : Session,
  code : String,
  input : String,
) -> Unit raise @utils.Fault {
  (self.make)(code, input)
}

///|
pub fn Session::choice_count(self : Session) -> UInt64 raise @utils.Fault {
  (self.choice_count)()
}

///|
pub fn Session::step(
  self : Session,
  index : UInt64,
) -> String raise @utils.Fault {
  (self.step)(index)
}

///|
pub fn Session::snapshot(self : Session) -> String raise @utils.Fault {
  (self.snapshot)()
}

///|
pub fn Session::restore(
  self : Session,
  text : String,
) -> Unit raise @utils.Fault {
  (self.restore)(text)
}

///|
pub fn Session::render(
  self : Session,
  text : String,
) -> String raise @utils.Fault {
  (self.render)(text)
}
