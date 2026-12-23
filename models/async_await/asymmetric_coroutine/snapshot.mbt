///|
fn env_json(env : Environment) -> Json {
  @utils.env_json(env.vars, n => @utils.jstr(n.to_string()))
}

///|
fn decode_env(j : Json) -> Environment raise @utils.Fault {
  let vars = @utils.decode_env(j, @utils.json_nat)
  @utils.unique(vars.map(pair => pair.0), "duplicate variable: ")
  { vars: @utils.env_sorted(vars), }
}

///|
pub impl @definition.Snapshot for State with fn encode(s) {
  @utils.object([
    ("code", @utils.jstr(@definition.Text::print(s.code))),
    ("active", @utils.jint(s.active)),
    ("globals", env_json(s.globals)),
    (
      "frames",
      @utils.jarray(
        s.frames.map(f => {
          @utils.object([
            ("pc", @utils.jint(f.pc)),
            ("locals", env_json(f.locals)),
          ])
        }),
      ),
    ),
  ])
}

///|
pub impl @definition.Snapshot for State with fn decode(j) {
  let code : Program = @definition.Text::parse(
    @utils.string(@utils.field(j, "code")),
  )
  let active = @utils.int(@utils.field(j, "active"))
  let items = @utils.array(@utils.field(j, "frames"))
  @utils.require(
    active >= 0 && active < code.tasks.length(),
    "invalid active task",
  )
  @utils.require(items.length() == code.tasks.length(), "invalid frame count")
  let frames : Array[Frame] = items.mapi((i, item) => {
    let pc = @utils.int(@utils.field(item, "pc"))
    @utils.require(pc >= 0 && pc <= code.tasks[i].body.length(), "invalid pc")
    { pc, locals: decode_env(@utils.field(item, "locals")), }
  })
  { code, active, frames, globals: decode_env(@utils.field(j, "globals")), }
}

///|
pub impl @definition.Render for State with fn render(s) {
  fn table(name : String, env : Environment) -> @definition.Block {
    @definition.text_table(
      name,
      ["variable", "value"],
      env.vars.map(p => [p.0, p.1.to_string()]),
    )
  }
  [
    @definition.titled("entry", s.code.tasks[s.code.entry].name),
    @definition.text_table(
      "tasks",
      ["task", "pc", "next"],
      s.code.tasks.mapi((i, t) => {
        let pc = s.frames[i].pc
        let next = if pc == t.body.length() {
          "end"
        } else {
          instruction_text(t.body[pc])
        }
        [t.name, pc.to_string(), next]
      }),
      highlight=s.active,
    ),
    table("globals", s.globals),
    @definition.container(
      "locals",
      s.frames.mapi((i, f) => table(s.code.tasks[i].name, f.locals)),
    ),
  ]
}
