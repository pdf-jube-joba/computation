///|
fn run_to_halt(session : @runtime.Session) -> String raise {
  for _ in 0..<50 {
    let outcome = session.step(0UL)
    if outcome != "{\"kind\":\"continue\"}" {
      return outcome
    }
  }
  fail("Machine did not halt")
}

///|
test "numbered branches agree with a structured loop" {
  let numbered = @runtime.session(@goto_expr_lang.model())
  let structured = @runtime.session(@expr.model())
  let goto_code =
    #|\if !(x > 0) || x + 1 < 1 \goto 4;
    #|y := y + x;
    #|x := x - 1;
    #|\goto 0;
    #|z := y - 7
  let while_code =
    #|\while (x > 0) [ y := y + x; x := x - 1 ]; z := y - 7
  for input in ["x = 0", "x = 3"] {
    numbered.make(goto_code, input)
    structured.make(while_code, input)
    assert_eq(run_to_halt(numbered), run_to_halt(structured))
  }
}

///|
test "a snapshot preserves the jump destination and grouped expressions" {
  let session = @runtime.session(@goto_expr_lang.model())
  let code =
    #|\goto 2; out := 999;
    #|out := (\if x < 2 \then 3 \else 4) + (\if x = 1 \then 5 \else 6);
  session.make(code, "x = 1")
  ignore(session.step(0UL))
  let snapshot = session.snapshot()
  let expected = "{\"kind\":\"halt\",\"foutput\":\"x = 1\\nout = 8\\n\"}"
  assert_eq(run_to_halt(session), expected)
  session.restore(snapshot)
  assert_eq(run_to_halt(session), expected)
}

///|
test "jump destinations are natural-number literals" {
  let session = @runtime.session(@goto_expr_lang.model())
  for code in ["\\if x = 0 \\goto x", "\\goto 0 + 1", "\\goto -1"] {
    let rejected = try {
      session.make(code, "x = 0")
      false
    } catch {
      _ => true
    }
    assert_true(rejected)
  }
  session.make("\\goto 99999999999999999999999", "")
  assert_eq(run_to_halt(session), "{\"kind\":\"halt\",\"foutput\":\"\"}")
}

///|
test "out of range choices leave the active state intact" {
  let session = @runtime.session(@goto_expr_lang.model())
  session.make("\\goto 0;", "")
  let before = session.snapshot()
  assert_eq(session.choice_count(), 1UL)
  for index in [1UL, 18446744073709551615UL] {
    let rejected = try {
      ignore(session.step(index))
      false
    } catch {
      _ => true
    }
    assert_true(rejected)
    assert_eq(session.snapshot(), before)
  }
  assert_eq(session.step(0UL), "{\"kind\":\"continue\"}")
}
