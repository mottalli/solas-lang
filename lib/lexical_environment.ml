(** Maps value identifiers to their corresponding bindings. Source locations are
    deliberately excluded from the key: two occurrences of the same name must
    compare equally. *)
module BindingMap = Map.Make (struct
  type t = Identifier.value_identifier

  let compare (Identifier.ValueIdentifier left : t)
      (Identifier.ValueIdentifier right : t) : int =
    String.compare left right
end)

type environment = Binding.binding BindingMap.t

(** An environment with no visible bindings. *)
let empty : environment = BindingMap.empty

(** Returns a new environment containing the given binding. If the name already
    exists, the new binding shadows it. The original environment remains
    unchanged. *)
let add (binding : Binding.binding) (environment : environment) : environment =
  BindingMap.add binding.identifier.value binding environment

(** Looks up a binding by name, returning None if it is not visible in the
    current environment. *)
let lookup (name : Identifier.value_identifier) (environment : environment) :
    Binding.binding option =
  BindingMap.find_opt name environment
