# Pure Lisp

`pure_lisp` evaluates a single S-expression with dynamic scope. Leave the
initial input empty. The evaluator ignores runtime input.

The special forms are `quote`, `cond`, `lambda`, and `label`. The initial
environment provides `atom`, `eq`, `cons`, `car`, and `cdr`. The evaluation
rules match [Simple Lisp](../simple_lisp/README.md) except that `eval` has
no built-in binding or primitive operation.

Functions are S-expressions. Applying a lambda extends the caller's environment
with parameter bindings. A `label` also binds the function's name during the
call so it can call itself.

```lisp
((label copy (lambda (xs)
   (cond ((atom xs) xs)
         (t (cons (car xs) (copy (cdr xs)))))))
 '(a b c))
; => (a b c)
```

See the [scope example](../README.md) for a comparison with Lexical Lisp.
