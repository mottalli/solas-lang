(** Maps resolved binding identities to runtime storage. *)
module BindingMap = Map.Make (struct
  type t = Binding.binding_id

  let compare (Binding.BindingId left : t) (Binding.BindingId right : t) : int =
    Int.compare left right
end)

(** A mutable storage location shared across lexical scopes. Assignments update
    its contents without replacing the cell. *)
type cell = Value.value ref

type environment = cell BindingMap.t

(** An environment with no allocated bindings. *)
let empty : environment = BindingMap.empty

(** Allocates a fresh cell for a binding and returns the extended environment.
    Each execution of a declaration gets its own cell. *)
let add (binding : Binding.binding) (initial_value : Value.value)
    (environment : environment) : environment =
  BindingMap.add binding.id (ref initial_value) environment

(** Retrieves a resolved binding's cell. The interpreter must allocate it
    before evaluating any reference, so a missing cell is an interpreter bug. *)
let lookup (binding : Binding.binding) (environment : environment) : cell =
  match BindingMap.find_opt binding.id environment with
  | Some cell -> cell
  | None ->
      let (Identifier.ValueIdentifier name) = binding.identifier.value in
      let (Binding.BindingId id) = binding.id in
      failwith
        (Printf.sprintf "Internal error: missing runtime binding '%s' (ID: %d)"
           name id)
