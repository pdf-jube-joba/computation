///|
test "choice count tracks the current redexes across step and restore" {
  let session = @runtime.session(@lambda_calculus.model())
  let code =
    #|f ((\fun x.x) a) ((\fun y.y) b) ((\fun z.z) c)
  session.make(code, "()")
  let initial = session.snapshot()
  assert_eq(session.choice_count(), 3UL)
  assert_eq(session.snapshot(), initial)
  assert_eq(session.step(1UL), "{\"kind\":\"continue\"}")
  let second_redex = session.snapshot()
  assert_eq(session.choice_count(), 2UL)
  session.restore(initial)
  assert_eq(session.choice_count(), 3UL)
  assert_eq(session.step(1UL), "{\"kind\":\"continue\"}")
  assert_eq(session.snapshot(), second_redex)
  session.restore(initial)
  ignore(session.step(0UL))
  assert_true(session.snapshot() != second_redex)
}

///|
test "an initial lambda normal form offers halting as its only choice" {
  let session = @runtime.session(@lambda_calculus.model())
  session.make("x", "()")
  assert_eq(session.choice_count(), 1UL)
  assert_eq(session.step(0UL), "{\"kind\":\"halt\",\"foutput\":\"x\"}")
}

///|
test "an idle worker cannot halt a coroutine with work in progress" {
  let session = @runtime.session(@coroutine.model())
  let code =
    #|\fn main { answer <- 42 }
  session.make(code, "2")
  assert_eq(session.choice_count(), 2UL)
  assert_eq(session.step(0UL), "{\"kind\":\"continue\"}")
  assert_eq(session.choice_count(), 1UL)
  assert_eq(session.step(0UL), "{\"kind\":\"continue\"}")
  assert_eq(session.step(0UL), "{\"kind\":\"continue\"}")
  assert_eq(session.step(0UL), "{\"kind\":\"continue\"}")
  assert_eq(
    session.step(0UL),
    "{\"kind\":\"halt\",\"foutput\":\"answer = 42\\n\"}",
  )
}
