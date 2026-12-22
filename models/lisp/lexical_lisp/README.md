# Lexical Lisp

`lexical_lisp` evaluates one S-expression with lexical scope and immutable bindings.
Use an empty initial input. Runtime input has no effect on evaluation.
The model has no assignment, I/O, or built-in `eval`.

## Lexical scope

A lambda captures the bindings in scope when it is evaluated. For example,
the function bound to `f` keeps the outer binding of `x`.

```lisp
((lambda (x)
   ((lambda (f)
      ((lambda (x) (f)) 'inner))
    (lambda () x)))
 'outer)
; => outer
```

The same expression returns `inner` in [Simple Lisp](../simple_lisp/README.md),
which looks up free variables in the caller's environment.

## Expressions and values

- `nil` and `()` denote the empty list. Only `nil` is false. Both `nil` and `t` evaluate to themselves.
- `'x` abbreviates `(quote x)`. Symbols are case-sensitive. Quoted lists and symbols are data, so applying `'car` or `'(lambda (x) x)` raises an error.
- `(cond (test body) ...)` evaluates tests in order and evaluates only the first matching body. It returns `nil` if no test succeeds.
- `(lambda (x ...) body)` creates a closure. Applications evaluate the operator and then each argument from left to right. The number of arguments must match the number of distinct parameters.
- `(label name (lambda (x ...) body))` binds the closure to its own name inside the body for recursion.
- `cons` builds pairs. `car` and `cdr` select their parts and return `nil` on the empty list. `atom` tests whether a value is anything other than a pair. `eq` recognizes matching symbols and two empty lists.

Functions can be passed as arguments or stored in pairs. The printer displays
them as `#<closure>` or `#<primitive car>`. Use a snapshot to preserve captured
bindings when resuming a computation.

## Example

This recursive function applies `car` to each element of a list.

```lisp
((label map (lambda (f xs)
   (cond ((atom xs) nil)
         (t (cons (f (car xs)) (map f (cdr xs)))))))
 car '((a b) (c d)))
; => (a c)
```
