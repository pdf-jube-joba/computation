///|
fn run(session : @runtime.Session) -> String raise {
  for _ in 0..<500 {
    let result = session.step("0")
    if result != "{\"kind\":\"continue\"}" {
      return result
    }
  }
  fail("Machine did not halt")
}

///|
test "a closure keeps the definition environment after return and shadowing" {
  let session = @runtime.session(@lexical_lisp.model())
  for
    code in [
      "(((lambda (x) (lambda () x)) 'outer))", "((lambda (x) ((lambda (f) ((lambda (x) (f)) 'inner)) (lambda () x))) 'outer)",
    ] {
    session.make(code, "")
    assert_eq(run(session), "{\"kind\":\"halt\",\"foutput\":\"outer\"}")
  }
}

///|
test "quoted data cannot be applied and eval is unbound" {
  let session = @runtime.session(@lexical_lisp.model())
  for
    code in [
      "('car '(a b))", "('(lambda (x) x) 'a)", "(eval 't)", "((lambda (x) (car x)) (lambda () t))",
    ] {
    session.make(code, "")
    let rejected = try {
      ignore(run(session))
      false
    } catch {
      _ => true
    }
    assert_true(rejected)
  }
}

///|
test "recursive closures, higher-order primitives, and snapshot restore" {
  let session = @runtime.session(@lexical_lisp.model())
  let code =
    #|((label map (lambda (f xs)
    #|  (cond ((atom xs) nil)
    #|        (t (cons (f (car xs)) (map f (cdr xs)))))))
    #| car '((a b) (c d)))
  session.make(code, "")
  for _ in 0..<20 {
    ignore(session.step("0"))
  }
  let snapshot = session.snapshot()
  ignore(session.render(snapshot))
  let expected = "{\"kind\":\"halt\",\"foutput\":\"(a c)\"}"
  assert_eq(run(session), expected)
  session.restore(snapshot)
  assert_eq(run(session), expected)
}

///|
test "snapshot and restore at each evaluation step" {
  let session = @runtime.session(@lexical_lisp.model())
  session.make("((car (cons ((lambda (x) (lambda () x)) 'saved) nil)))", "")
  for _ in 0..<100 {
    let snapshot = session.snapshot()
    ignore(session.render(snapshot))
    session.restore(snapshot)
    let result = session.step("0")
    if result != "{\"kind\":\"continue\"}" {
      assert_eq(result, "{\"kind\":\"halt\",\"foutput\":\"saved\"}")
      break
    }
  } nobreak {
    fail("Machine did not halt")
  }
}
