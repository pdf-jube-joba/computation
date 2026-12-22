# Simple Lisp

For lexical closures, see [Lexical Lisp](../lexical_lisp/README.md).

S 式をコードと値の両方に使う、動的スコープの小さな Lisp。
代入や入出力の副作用はなく、`quote` でコードを値にし、`eval` で値をコードとして評価できる。
以前の設計メモに代えて、ここでは実装の評価規則を定義する。

## S 式

値は空リスト `nil`、シンボル、cons 対のいずれか。
`()` と `nil` は同じ値で、出力では `nil` に統一する。
`(a b c)` は `(a . (b . (c . nil)))` の略記で、`(a b . c)` のような dotted list も使える。
`'x` は `(quote x)` の略記。`;` から行末まではコメント。
シンボルは大文字・小文字を区別する。数値や文字列は特別扱いせず、例えば `123` もシンボルになる。

`nil` と `t` は自己評価する定数で、変数として束縛できない。
それ以外のシンボルの評価は環境からの検索で、未束縛ならエラー。
条件では `nil` だけが偽で、それ以外の値はすべて真。

## 評価規則

| 形式 | 意味 |
| --- | --- |
| `(quote datum)` | `datum` を評価せず返す |
| `(cond (test body) ...)` | 条件を左から評価し、最初に真になった節の本体だけを評価する。該当なし、または節が空なら `nil` |
| `(lambda (x ...) body)` | 環境を保存せず、この S 式自体を関数値として返す |
| `(label name (lambda (x ...) body))` | 自分を `name` で参照できる再帰関数の S 式を返す |
| `(operator arg ...)` | 演算子、引数の順に左から評価して適用する |

`quote`、`cond`、`lambda`、`label` はリスト先頭で認識する特殊形式。
通常の適用では、演算子も各引数も同じ呼び出し元の環境で評価する。
引数の評価がすべて済んでから、仮引数を値に束縛して本体を評価する。
引数の数は一致する必要があり、仮引数の重複はエラー。
`label` は本体の評価時に関数自身の束縛を追加する。仮引数の束縛はそれより優先する。

関数本体で使う環境は **呼び出し時の環境** を拡張したもの。
定義時の環境を持つクロージャは作らない。
呼び出しを抜けると呼び出し元の環境に戻る。
束縛は環境で管理するため、式の置換やアルファ変換は行わない。

```lisp
((lambda (x)
   ((lambda (f)
      ((lambda (x) (f)) 'inner))
    (lambda () x)))
 'outer)
; => inner
```

定義した場所から返された関数も、定義時の束縛を保持しない。
例えば `(((lambda (x) (lambda () x)) 'gone))` は未束縛の `x` でエラーになる。

## 組み込み関数と eval

初期環境には次の名前を同名のシンボルとして束縛している。
適用時にこれらのシンボルを組み込み関数として扱うため、関数を引数として渡したり、別名に束縛したりできる。
通常の変数と同様に、その名前を仮引数で隠すこともできる。

| 関数 | 結果 |
| --- | --- |
| `(atom x)` | `x` がシンボルまたは `nil` なら `t`、cons 対なら `nil` |
| `(eq x y)` | 同じシンボル、または両方 `nil` なら `t`。それ以外は `nil`。リストの構造比較はしない |
| `(cons x y)` | `x` と `y` の cons 対 |
| `(car x)` / `(cdr x)` | cons 対の左 / 右。`nil` には `nil`、ほかのシンボルにはエラー |
| `(eval x)` | 引数を評価して得た S 式を、`eval` の呼び出し位置の環境でさらに評価する |

`eval` は引数を一つ取る通常の関数。環境を明示的に渡す第二引数はない。
`quote` と組み合わせることで、組み立てたコードにも現在の動的な束縛が見える。
関数値も S 式なので、`car` などで調べたり、`cons` で組み立てたりできる。

```lisp
((lambda (x) (eval 'x)) 'dynamic)
; => dynamic

(eval (cons 'cons (cons ''a (cons ''b nil))))
; => (a . b)

('(lambda (x) x) 'data)
; => data
```

## 再帰とステップ実行

`label` によるリストの連結：

code:

```text
((label append
   (lambda (xs ys)
     (cond ((eq xs nil) ys)
           (t (cons (car xs) (append (cdr xs) ys))))))
 '(a b) '(c d))
```

結果は `(a b c d)`。
The `simple_lisp` model takes a single S-expression as code and an empty initial input. It ignores runtime input and returns the resulting S-expression when it halts.

評価器は評価・値の返却・関数適用を明示した継続付き抽象機械で、
一回の step で一つの遷移を進める。`eval` や再帰もこの機械上で実行する。
描画には現在の式、動的環境、継続を表示し、snapshot から途中状態を復元できる。

```text
(eval '(cons 'a '(b)))
```

一回の step で一段階進む。最終結果は `(a b)`。
