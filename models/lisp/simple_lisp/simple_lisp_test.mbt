///|
test "dynamic scope and eval see the caller's bindings" {
  let session = @runtime.session(@simple_lisp.model())
  for
    code in [
      "((lambda (x) (eval 'x)) 'inner)", "((lambda (x) ((lambda (f) ((lambda (x) (f)) 'inner)) (lambda () x))) 'outer)",
      "('(lambda (x) x) 'inner)",
    ] {
    session.make(code, "")
    for _ in 0..<100 {
      let result = session.step(0UL)
      if result != "{\"kind\":\"continue\"}" {
        assert_eq(result, "{\"kind\":\"halt\",\"foutput\":\"inner\"}")
        break
      }
    } nobreak {
      fail("Machine did not halt")
    }
  }
}

///|
test "snapshot and restore at each evaluation step" {
  let session = @runtime.session(@simple_lisp.model())
  session.make("(eval '(cons 'a 'b))", "")
  for _ in 0..<100 {
    let snapshot = session.snapshot()
    ignore(session.render(snapshot))
    session.restore(snapshot)
    let result = session.step(0UL)
    if result != "{\"kind\":\"continue\"}" {
      assert_eq(result, "{\"kind\":\"halt\",\"foutput\":\"(a . b)\"}")
      break
    }
  } nobreak {
    fail("Machine did not halt")
  }
}
