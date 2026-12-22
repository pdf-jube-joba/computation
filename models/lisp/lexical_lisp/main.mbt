///|
pub type Sexp = @lisp.Sexp

///|
pub type Code = Sexp

///|
pub type Ainput = Unit

///|
pub type Foutput = Sexp

///|
pub type State = @lisp.State

///|
pub fn model() -> @definition.Model[Code, Ainput, Foutput, State] {
  @lisp.lexical_lisp()
}
