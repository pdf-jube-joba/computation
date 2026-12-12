///|
pub fn make(code : String, ainput : String) -> Result[Unit, String] {
  try Ok(machine.make(code, ainput)) catch { @utils.Fault(message) => Err(message) }
}

///|
pub fn choice_count() -> Result[UInt64, String] {
  try Ok(machine.choice_count()) catch { @utils.Fault(message) => Err(message) }
}

///|
pub fn step(index : UInt64) -> Result[String, String] {
  try Ok(machine.step(index)) catch { @utils.Fault(message) => Err(message) }
}

///|
pub fn snapshot() -> Result[String, String] {
  try Ok(machine.snapshot()) catch { @utils.Fault(message) => Err(message) }
}

///|
pub fn restore(snapshot : String) -> Result[Unit, String] {
  try Ok(machine.restore(snapshot)) catch { @utils.Fault(message) => Err(message) }
}

///|
pub fn render(snapshot : String) -> Result[String, String] {
  try Ok(machine.render(snapshot)) catch { @utils.Fault(message) => Err(message) }
}
