type source_span = {
  start_position : Lexing.position;
  end_position : Lexing.position;
}

(** A value and the exact part of the source where it appears. *)
type 'a located = { value : 'a; span : source_span }

let make_span (start_position : Lexing.position)
    (end_position : Lexing.position) : source_span =
  { start_position; end_position }
