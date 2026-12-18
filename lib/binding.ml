(** Uniquely identifies a binding within a single type-checking run. Shadowing
    introduces a new binding with a different identity. *)
type binding_id = BindingId of int

(** Determines whether a binding can be reassigned. *)
type mutability = Immutable | Mutable

(** A resolved binding, shared by its declaration and all references to it. Its
    identifier preserves the original declaration location for diagnostics and
    debugging. *)
type binding = {
  id : binding_id;
  identifier : Ast.value_identifier;
  solas_type : Types.solas_type;
  mutability : mutability;
}
