# 小さな計算モデル

| モデル | registry 名 | 内容 |
| --- | --- | --- |
| [Brainfuck](brainfuck/README.md) | `brainfuck` | 8 bit セルと 8 命令、バイト列の入出力 |
| [SKI 計算](ski_calculus/README.md) | `ski_calculus` | S・K・I の左端最外簡約 |
| [P′′](p_double_prime/README.md) | `p_double_prime` | 左無限テープ上の R・λ・反復 |

いずれも一段階ずつ実行でき、途中状態の描画と snapshot の保存・復元に対応する。
These models ignore runtime input. Each step executes one instruction in Brainfuck or P′′, or one reduction in SKI. A step from a completed state returns the final result.

ループの括弧対応とテープ操作は `utils/data/` にある。

[state_jump](state_jump/spec.md) は未実装の設計メモ。
