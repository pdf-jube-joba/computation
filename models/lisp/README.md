# Lisp models

This package defines S-expressions and their text and JSON representations. Each subpackage implements its own evaluator, machine state, snapshot format, and renderer.
Choose a model by how it resolves free variables and whether it provides `eval`.

| Model | Scope | Captures the definition environment | Built-in `eval` |
| --- | --- | --- | --- |
| [Pure Lisp](pure_lisp/README.md) | Dynamic | No | No |
| [Simple Lisp](simple_lisp/README.md) | Dynamic | No | Yes |
| [Lexical Lisp](lexical_lisp/README.md) | Lexical | Yes | No |

Try this expression in each model.

```lisp
((lambda (x)
   ((lambda (f)
      ((lambda (x) (f)) 'inner))
    (lambda () x)))
 'outer)
```

Pure Lisp and Simple Lisp return `inner` because the caller binds `x` to that symbol.
Lexical Lisp returns `outer` because the function captures the binding of `x` when it is created.
Only Simple Lisp can evaluate `(eval '(cons 'a nil))` using a built-in function.
