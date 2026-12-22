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
      let result = session.step("0")
      if result != "{\"kind\":\"continue\"}" {
        assert_eq(result, "{\"kind\":\"halt\",\"foutput\":\"inner\"}")
        break
      }
    } nobreak {
      fail("Machine did not halt")
    }
  }
}
