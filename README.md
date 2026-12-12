# computation
計算モデルとコンパイラのいろいろ

## 実装について
プログラムは moonbit で書いてる

## wasm component のビルドに必要なもの
- Node.js, MoonBit, wit-bindgen-cli 0.63.0, and wasm-tools

計算モデルやコンパイラは wasm component にコンパイルされて、その規約は `computation.wit` にある。
`make components` runs `scripts/build-components.mjs`.
ちょっとテンプレートっぽいことをやっているので、普通に moonbit でビルドしようとするのが厳しかったはず。

## web 用に component を変換する
- Bash, Node.js, and jco

## ビルド
ソースコードを AI が見れば使い方は分かると思うので、解説は書かない。
（ **書かない** と明示しないと AI が勝手に書いちゃう。）

Use `make` to run both stages or `make web` to convert existing Components. The default directories are `target/component/` and `target/web/`. Override them with `COMPONENT_DIR` and `WEB_DIR`.

## wasm component
1インスタンスが1マシンとする。
### model

| 関数 | 動作 |
| --- | --- |
| `make(code, ainput)` | プログラムと初期入力を解析し、状態を作る |
| `choice-count()` | Return the number of available actions as an unsigned 64-bit integer |
| `step(index)` | Execute the action at the given zero-based unsigned 64-bit index and return a JSON result |
| `snapshot()` | 現在の状態を文字列として返す |
| `restore(snapshot)` | 保存した状態を復元する |
| `render(snapshot)` | 渡された状態を描画用 JSON 文字列にする |

```json
{"kind":"continue"}
{"kind":"halt","foutput":"最終出力"}
```

`choice-count()` reads the current state. A deterministic action, including halting, counts as one choice. Valid indices satisfy `0 <= index < choice-count()`. An invalid index returns an error without advancing the machine. The selected action may still report a program error.

作成直後と停止後は未初期化で、`step` / `snapshot` はエラーになる。
成功した `make` / `restore` / `step` だけが状態を更新し、停止すると状態を破棄する。
`render` は現在の状態を読まず、変更もしない。別インスタンスの状態は独立する。

## compiler

`compile-code`, `encode-ainput`, and `decode-foutput`.
いずれも文字列を受け取り、変換後の文字列またはエラーを返す。
