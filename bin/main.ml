open Solas

let run (filename : string) : int =
  let run_channel (channel : In_channel.t) : int =
    let lexbuf : Lexing.lexbuf = Lexing.from_channel channel in
    Lexing.set_filename lexbuf filename;

    try
      let expression : Ast.expression = Parser.program Lexer.token lexbuf in
      let result : (Value.value, Diagnostic.diagnostic) result =
        Result.bind (Type_checker.check expression) Interpreter.eval
      in
      match result with
      | Ok value ->
          Printf.printf "AST: %s\n" (Ast.to_string expression);
          Printf.printf "Result: %s\n" (Value.to_string value);
          0
      | Error diagnostic ->
          Diagnostic.report diagnostic.span.start_position diagnostic.message;
          1
    with
    | Lexer.Error message ->
        Diagnostic.report (Lexing.lexeme_start_p lexbuf) message;
        1
    | Parser.Error ->
        let token : string = Lexing.lexeme lexbuf in
        let message : string =
          if token = "" then "unexpected end of file"
          else Printf.sprintf "unexpected token '%s'" token
        in
        Diagnostic.report (Lexing.lexeme_start_p lexbuf) message;
        1
  in
  In_channel.with_open_text filename run_channel

let () =
  match Sys.argv with
  | [| _; filename |] -> (
      try exit (run filename)
      with Sys_error message ->
        prerr_endline message;
        exit 1)
  | _ ->
      prerr_endline "Usage: solas <filename>";
      exit 1
