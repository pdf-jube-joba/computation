///|
pub impl @definition.Snapshot for State with fn encode(value) {
  encode(value)
}

///|
pub impl @definition.Snapshot for State with fn decode(value) {
  decode(value)
}

///|
pub impl @definition.Render for State with fn render(s) {
  let (mode, focus, env) = match s.control {
    Eval(e, env) => ("eval", @lisp.print(e), env)
    Return(v, env) => ("return", @lisp.print(display(v)), env)
    Apply(f, args, env) => {
      let xs = [f]
      xs.append(args)
      ("apply", @lisp.print(@lisp.list(xs.map(display))), env)
    }
  }
  [
    @definition.titled("code", @lisp.print(s.code)),
    @definition.text_table("state", ["field", "value"], [
      ["mode", mode],
      ["focus", focus],
    ]),
    @definition.text_table(
      "env",
      ["name", "value"],
      env.map(p => [p.0, @lisp.print(display(p.1))]),
    ),
    @definition.text_table(
      "kont",
      ["depth", "frame"],
      s.kont.mapi((i, f) => [i.to_string(), fj(f).stringify()]),
    ),
  ]
}
