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
test "symmetric tasks resume in loops and only share explicit globals" {
  let source =
    #|\task b {
    #|  \while x < 3 {
    #|    x = x + 1;
    #|    \set total <- \get total + x * 2;
    #|    \jump a;
    #|  }
    #|}
    #|\task a {
    #|  \while x != 0 {
    #|    x = x - 1;
    #|    \jump b;
    #|  }
    #|  result = \get total;
    #|}
    #|a
  assert_eq(run(source, "x = 3"), "x = 0\nresult = 12\n")
}

///|
test "a jump as the final instruction suspends at the end" {
  assert_eq(
    run("\\task a { \\jump b; } \\task b { \\jump a; } a", "x = 9"),
    "x = 9\n",
  )
}

///|
test "symmetric transfers can pass through a third task inside nested loops" {
  let source =
    #|\task a {
    #|  \while x != 0 {
    #|    \while \get count < 2 {
    #|      \jump b;
    #|    }
    #|    x = x - \get count;
    #|  }
    #|}
    #|\task b { \jump c; \jump c; }
    #|\task c {
    #|  \while 1 == 1 {
    #|    \set count <- \get count + 1;
    #|    \jump a;
    #|  }
    #|}
    #|a
  assert_eq(run(source, "x = 2"), "x = 0\n")
}

///|
test "control must return to the entry task before termination" {
  let result = Ok(run("\\task a { \\jump b; } \\task b {} a", "")) catch {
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
      "\\task a {} b", "\\task a {} \\task a {} a", "\\task a { \\jump b; } a", "\\task a { \\yield; } a",
    ] {
    let result : Result[Program, _] = Ok(@definition.Text::parse(source)) catch {
      e => Err(e)
    }
    guard result is Err(_) else { fail(source) }
  }
}
