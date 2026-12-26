///|
fn run(source : String, input : String) -> String raise @utils.Fault {
  let code : Program = @definition.Text::parse(source)
  let mut state = make(code, @definition.Text::parse(input))
  for i = 0; i < 100; i = i + 1 {
    let snapshot = @definition.Snapshot::encode(state)
    state = @definition.Snapshot::decode(snapshot)
    match step(state) {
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
      "\\main a { \\if x == 0 \\then { \\nop; } }", "\\main a { \\if x == 0 { \\nop; } \\else {} }",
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

///|
test "branches resume after transfers inside a loop" {
  let source =
    #|\main a {
    #|  \while x < 2 {
    #|    \if x == 0 \then {
    #|      \resume b;
    #|      x = x + 1;
    #|    } \else {
    #|      \if \get ready == 1 \then { \nop; } \else { x = 10; };
    #|      \resume b;
    #|      x = x + \get ready;
    #|    }
    #|  }
    #|}
    #|\task b {
    #|  \if 1 == 1 \then {
    #|    \set ready <- 1;
    #|    \yield;
    #|    \set ready <- 2;
    #|  } \else { \nop; }
    #|  \yield;
    #|}
  assert_eq(run(source, "x = 0"), "x = 3\n")
}

///|
test "nop takes one step and preserves the input" {
  let code : Program = @definition.Text::parse("\\main a { \\nop; }")
  let state = make(code, @definition.Text::parse("x = 7"))
  guard step(state) is Continue(next) else { fail("expected nop") }
  guard step(next) is Halt(output) else { fail("expected halt") }
  assert_eq(@definition.Text::print(output), "x = 7\n")
}
