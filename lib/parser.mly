%{
  open Ast
%}

%token <int> INT
%token PLUS MINUS STAR
%token LPAREN RPAREN
%token EOF

%left PLUS MINUS
%left STAR

%start <Ast.expr> program
%type <Ast.expr> expr

%%

program:
  | expression = expr EOF { expression }

expr:
  | number = INT                  { Int number }
  | left = expr PLUS right = expr { Add (left, right) }
  | left = expr MINUS right = expr { Subtract (left, right) }
  | left = expr STAR right = expr { Multiply (left, right) }
  | LPAREN expression = expr RPAREN { expression }
