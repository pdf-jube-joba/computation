///|
fn run(source : String, input : String) -> String raise @utils.Fault {
  let code : Program = @definition.Text::parse(source)
  let mut state = make(code, @definition.Text::parse(input))
  for i = 0; i < 100; i = i + 1 {
    let snapshot = @definition.Snapshot::encode(state)
    state = @definition.Snapshot::decode(snapshot)
    match step(state, @utils.zero()) {
      Continue(next) => state = next
      Halt(output) => return @definition.Text::print(output)
    }
  }
  @utils.error("step limit exceeded")
}

///|
test "resume continues after yield and returns to main" {
  let source =
    #|\main start {
    #|  \set x <- x;
    #|  \resume worker;
    #|  x = \get x;
    #|  \resume worker;
    #|  y = \get x;
    #|}
    #|\task worker {
    #|  x = \get x + 1;
    #|  \set x <- x;
    #|  \yield;
    #|  \set x <- x * 2;
    #|  \yield;
    #|}
  assert_eq(run(source, "x = 7"), "x = 8\ny = 16\n")
}

///|
test "control must return to the entry task before termination" {
  let result = Ok(run("\\main a { \\resume b; } \\task b {}", "")) catch {
    e => Err(e)
  }
  guard result is Err(@utils.Fault(msg)) else {
    fail("expected abnormal termination")
  }
  assert_eq(msg, "non-entry task terminated: b")
}

///|
test "reject invalid transfers and declarations before execution" {
  for
    source in [
      "\\main a { \\while 0 != 0 { \\yield; } }", "\\main a {} \\task b { \\resume b; }",
      "\\main a { \\resume a; }", "\\main a { \\jump a; }", "\\main a {} \\main b {}",
      "\\task a {}",
    ] {
    let result : Result[Program, _] = Ok(@definition.Text::parse(source)) catch {
      e => Err(e)
    }
    guard result is Err(_) else { fail(source) }
  }
}
