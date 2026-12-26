対象じゃなくて主と従のある例を考える。
制御権は一時的に主から従へ渡されて、又貸しはできないモデル。
(`\set` と `\get` はあり。)

```
\main a {
  x = 1;
  \while x != 0 {
    x = x + 1;
    \resume b;
  }
}

\task b {
  x = 1;
  \while x != 0 {
    x = x * 2;
    \yield;
  }
}
```

`\main` の中でしか `\resume {\task の名前}` は書けなくて、 `\task` の中でしか `\yield` は書けない。
それ以外は同じ。 

## Conditional statements and nop

Both branches are required. The condition uses the same expressions as `\while`.

```text
\if x == 0 \then {
  \nop;
} \else {
  x = x - 1;
}
```

`\nop;` advances the program counter by one step and leaves all variables unchanged.
