The [`coworker` model](../coworker/spec.md) lets tasks poll for completion. This model adds blocking and notification through `async` and `await`.
what color of your function の話があるので、関数は async と non async に分けられて、 non async は普通にやる。
async について、普通に呼ぶ場合はそのまま stack にのせたり、 run の場合は別の stack に分けたりするが、そこはどうやってもいい。
When a task executes `await`, it suspends its stack and records which task it is waiting for.