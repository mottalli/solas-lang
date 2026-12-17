type source_span = {
  start_position : Lexing.position;
  end_position : Lexing.position;
}

let make_span (start_position : Lexing.position)
    (end_position : Lexing.position) : source_span =
  { start_position; end_position }
