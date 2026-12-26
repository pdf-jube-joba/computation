coworker は実行する主体っぽいものが複数いたので、一旦一つにしたものを考える。
こういう言語
```
\task a {
  x = 1;
  \while x != 0 {
    x = x + 1;
    \jump b;
  }
}

\task b {
  x = 1;
  \while x != 0 {
    x = x * 2;
    \jump a;
  }
}

a
```

制御権みたいなものがただ1つあり、タスクはそれぞれ対等な関係として、お互いがお互いに jump して制御権を渡す。
jump された方は処理を再開する。
各タスクの持つ変数は局所的とする。

最後に書いた a から処理を初めて、入力は a の局所変数に与える。
a に制御権が戻らないうちに処理が終了したら異常な終了として、
a に制御が戻って処理が終わったら、出力は a の局所変数の状態にする。

直観的な意味の与え方
各タスクごとに（行番号、局所変数環境）を持っていて、今どのタスクを実行しているかだけを覚えておけばいい。

> [!note]
> while 言語だと行番号による定義以外もありそうだが、よくある small step で変形していくやり方はうまくいかなかった。
> 単なる jump 文と `seq (jump "a") stmt` みたいな連結の文に対してそれぞれ定義する必要があって、うまいこと統一的に書けない。
> やろうとすると、 `stmt array` を継続( `rest`, このあと実行する文の配列 ) に持って seq の場合は `(seq s1 s2, rest)` に対して `(s1, s2 :: rest)` を返すと簡単に書ける。
> ただ、 coroutine がうまれた最初の方の時代では、まだ while もないし継続っぽいものもあまりなかったようで、
> 多分素朴には行番号があってそう。

---

ただ、これだと b の中でどんな計算をやっても a に結果を持ってくることができない。
グローバル変数だけ用意しておいて、 `\set {var} <- {expr}` の stmt と `\get {var}` の expr だけ用意しておけばいい。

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
