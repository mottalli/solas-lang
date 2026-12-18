(** An identifier for a binding, parameter, function or field. The lexer ensures
    that it starts with a lowercase ASCII letter. *)
type value_identifier = ValueIdentifier of string

(** An identifier for a type, trait, variant or type parameter. The lexer
    ensures that it starts with an uppercase ASCII letter. *)
type type_identifier = TypeIdentifier of string
