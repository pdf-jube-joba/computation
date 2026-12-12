///|
struct State {
  circuit : Circuit
  initial_input : Signal
}

///|
fn render(c : Circuit) -> Array[@definition.Block] {
  let (verts, input_maps, output_maps) = match c {
    Gate(_) => {
      let owner = External(kind(c))
      (
        [(owner, c)],
        pins_of(c, true).map(p => (p, p)),
        pins_of(c, false).map(p => (p, p)),
      )
    }
    Mix(m) =>
      (
        m.verts.map(entry => (Internal(entry.0), entry.1)),
        mix_pins(m, true).map(p => {
          (map_internal(m.kind, m.inpin_maps, p), (Internal(p.0), p.1))
        }),
        mix_pins(m, false).map(p => {
          (map_internal(m.kind, m.otpin_maps, p), (Internal(p.0), p.1))
        }),
      )
    Iter(i) =>
      (
        i.used.mapi((n, child) => (Instance(n), child)),
        iter_pins(i, true).map(p => (p, p)),
        iter_pins(i, false).map(p => (p, p)),
      )
  }
  let names = @utils.supply()
  for entry in verts {
    match entry.0 {
      Internal(n) | External(n) => names.reserve(n)
      _ => ()
    }
  }
  let instances : Map[Int32, String] = Map([])
  fn display(o : Owner) -> String {
    match o {
      Instance(id) =>
        match instances.get(id) {
          Some(name) => name
          None => {
            let name = names.fresh("instance")
            instances[id] = name
            name
          }
        }
      _ => owner_text(o)
    }
  }
  let inputs = input_maps.map(entry => [display(entry.0.0), entry.0.1])
  let output_rows = output_maps.map(entry => {
    let value = match get(verts, entry.1.0) {
      Some(child) => {
        let mut value = "?"
        for output in outputs(child) {
          if output.0.1 == entry.1.1 {
            value = bool_text(output.1)
            break
          }
        }
        value
      }
      None => "?"
    }
    [display(entry.0.0), entry.0.1, value]
  })
  let vertices = []
  for entry in verts {
    for output in outputs(entry.1) {
      vertices.push([display(entry.0), output.0.1, bool_text(output.1)])
    }
  }
  [
    @definition.titled("kind", kind(c)),
    @definition.text_table("inputs", ["name", "pin"], inputs),
    @definition.text_table("outputs", ["name", "pin", "value"], output_rows),
    @definition.text_table("verts", ["vert", "pin", "value"], vertices),
  ]
}

///|
fn make(code : Circuit, input : Ainput) -> State raise @utils.Fault {
  let pins = pins_of(code, true)
  for entry in input.values {
    @utils.require(
      pins.contains(entry.0),
      "Unknown input pin: " + pin_text(entry.0),
    )
  }
  { circuit: code, initial_input: input.values, }
}

///|
fn step(
  s : State,
  _input : @utils.Nat,
) -> @definition.Transition[State, Foutput] raise @utils.Fault {
  if halted(s.circuit) {
    return @definition.Halt({ values: outputs(s.circuit), })
  }
  let circuit = tick(s.circuit, s.initial_input)
  if halted(circuit) {
    @definition.Halt({ values: outputs(circuit), })
  } else {
    @definition.Continue({ circuit, initial_input: [], })
  }
}

///|
pub fn model() -> @definition.Model[Code, Ainput, Foutput, State] {
  @definition.Model(make=(code, input) => make(code, input), step=(state, input) => {
    step(state, input)
  })
}
