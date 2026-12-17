type diagnostic = { message : string; span : Source.source_span }

let error (span : Source.source_span) (message : string) :
    ('a, diagnostic) result =
  Error { message; span }

let report (position : Lexing.position) (message : string) : unit =
  let column : int = position.pos_cnum - position.pos_bol + 1 in
  Printf.eprintf "%s:%d:%d: error: %s\n" position.pos_fname position.pos_lnum
    column message
