# computation
計算モデルとコンパイラのいろいろ

## 実装について
Moonbit で書いてる。
Component builds require Bash, jq, MoonBit, wit-bindgen-cli with MoonBit support, and wasm-tools. The build uses the first `wit-bindgen` on `PATH` and checks the generated post-return code for compatibility. Web builds also use Node.js and jco.
計算モデルやコンパイラは wasm component にコンパイルされて、その規約は `computation.wit` にある。

## ビルド
Use `bash scripts/build-components.sh` to build Components, or pass `--list` to see the available entries. Build Web assets with `node scripts/build.mjs --target=web`.
ソースコードを AI が見れば使い方は分かると思うので、解説は書かない。
（ **書かない** と明示しないと AI が勝手に書いちゃう。）

Component output: `target/component/<name>.wasm`. Web output: `target/web/`. Use `--out-dir PATH` to override the selected target's output directory.

## wasm component
1インスタンスが1マシンとする。
### model

| 関数 | 動作 |
| --- | --- |
| `make(code, ainput)` | プログラムと初期入力を解析し、状態を作る |
| `step(rinput)` | Advance one step with a decimal natural number and return the JSON shown below |
| `snapshot()` | 現在の状態を文字列として返す |
| `restore(snapshot)` | 保存した状態を復元する |
| `render(snapshot)` | 渡された状態を描画用 JSON 文字列にする |

```json
{"kind":"continue"}
{"kind":"halt","foutput":"最終出力"}
```

Use `0` for models that ignore runtime input. The string argument represents an arbitrary-precision natural number. Invalid input leaves the machine state intact.

作成直後と停止後は未初期化で、`step` / `snapshot` はエラーになる。
成功した `make` / `restore` / `step` だけが状態を更新し、停止すると状態を破棄する。
`render` は現在の状態を読まず、変更もしない。別インスタンスの状態は独立する。

## compiler

`compile-code`、`encode-ainput`、`encode-rinput`、`decode-foutput`。
いずれも文字列を受け取り、変換後の文字列またはエラーを返す。
