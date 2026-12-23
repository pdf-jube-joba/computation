///|
fn run(code : String) -> String raise {
  let session = @runtime.session(@pure_lisp.model())
  session.make(code, "")
  for _ in 0..<500 {
    let result = session.step(0UL)
    if result != "{\"kind\":\"continue\"}" {
      return result
    }
  }
  fail("Machine did not halt")
}

///|
test "free variables use the caller's environment" {
  let code = "((lambda (x) ((lambda (f) ((lambda (x) (f)) 'inner)) (lambda () x))) 'outer)"
  assert_eq(run(code), "{\"kind\":\"halt\",\"foutput\":\"inner\"}")
}

///|
test "eval is neither bound nor callable as a primitive" {
  for code in ["(eval 't)", "('eval 't)"] {
    let rejected = try {
      ignore(run(code))
      false
    } catch {
      @utils.Fault(_) => true
      other => raise other
    }
    assert_true(rejected)
  }
}

///|
test "label supports recursive list processing" {
  let code =
    #|((label copy (lambda (xs)
    #|   (cond ((atom xs) xs)
    #|         (t (cons (car xs) (copy (cdr xs)))))))
    #| '(a b c))
  assert_eq(run(code), "{\"kind\":\"halt\",\"foutput\":\"(a b c)\"}")
}

///|
test "snapshot and restore at each evaluation step" {
  let session = @runtime.session(@pure_lisp.model())
  session.make("(cond (nil 'ignored) (t (cons 'a 'b)))", "")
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
