///|
test "initial signals survive a snapshot and drive the output on the halt tick" {
  let session = @runtime.session(@logic_circuit.model())
  let code =
    #|\graph: main {
    #|  \in {I}
    #|  \out {O=Data.OUT}
    #|  B, \BR_F {IN=I}
    #|  Data, \DLY_F {IN=B.OUT0}
    #|  Stop, \END {IN=B.OUT1}
    #|}
  session.make(code, "@main.I=\\true")
  let before_first_tick = session.snapshot()
  assert_eq(session.step("0"), "{\"kind\":\"continue\"}")
  let after_first_tick = session.snapshot()
  let halt = "{\"kind\":\"halt\",\"foutput\":\"@main.O=\\\\true\"}"
  assert_eq(session.step("0"), halt)
  session.restore(before_first_tick)
  assert_eq(session.step("18446744073709551616"), "{\"kind\":\"continue\"}")
  assert_eq(session.snapshot(), after_first_tick)
  assert_eq(session.step("1"), halt)
}

///|
test "the initial signal is supplied on the first tick only" {
  let session = @runtime.session(@logic_circuit.model())
  let code =
    #|\graph: main { \in {I} \out {O=D.OUT} D, \DLY_F {IN=I} }
  session.make(code, "@main.I=\\true")
  ignore(session.step("0"))
  assert_true(session.snapshot().contains("\"state\":true"))
  ignore(session.step("1"))
  assert_true(session.snapshot().contains("\"state\":false"))
}

///|
test "an initial signal starts an empty iterator" {
  let session = @runtime.session(@logic_circuit.model())
  let code =
    #|\graph: cell { \in {I} \out {} Stop, \END {IN=I} }
    #|\iter: main { cell, \next {} \prev {} }
  session.make(code, "")
  assert_eq(session.step("0"), "{\"kind\":\"continue\"}")
  session.make(code, "@main.I=\\true")
  assert_eq(session.step("0"), "{\"kind\":\"halt\",\"foutput\":\"\"}")
}

///|
test "invalid initial assignments preserve the active circuit" {
  let session = @runtime.session(@logic_circuit.model())
  let code =
    #|\graph: main { \in {I} \out {O=D.OUT} D, \DLY_F {IN=I} }
  session.make(code, "@main.I=\\true")
  let before = session.snapshot()
  for input in ["@main.O=\\true", "@main.I=\\true, @main.I=\\false"] {
    let rejected = try {
      session.make(code, input)
      false
    } catch {
      _ => true
    }
    assert_true(rejected)
    assert_eq(session.snapshot(), before)
  }
}
