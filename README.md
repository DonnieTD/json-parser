# JSON Parser — From First Principles (Haskell)

A clean, principled JSON parser written from scratch in Haskell using Functor, Applicative, and Alternative. No parser libraries, no shortcuts.

This project serves as a capstone exercise in functional programming and language design. It demonstrates how a real-world language (JSON, RFC 8259) can be parsed, validated, and transformed into a semantic AST using only foundational abstractions.

---

## Highlights

- Written entirely from first principles
- No Parsec, Megaparsec, or Attoparsec
- Explicit grammar encoded directly in code
- RFC-aligned within documented scope
- Clear separation of syntax and semantics
- Typed error reporting with Either ParseError
- Built-in test harness
- Readable, pedagogical, extensible

This is not a toy parser. It is a minimal, honest language frontend.

---

## Design Philosophy

The parser is built on a very small core abstraction:

newtype Parser a = Parser { runParser :: String -> Either ParseError (String, a) }

From this, we derive:

- Functor: transform results without touching input
- Applicative: sequence grammar rules
- Alternative: express choice and failure

This mirrors how real compilers and interpreters are structured, without industrial complexity.

Grammar is code. Code is proof of understanding.

---

## Supported JSON Features

### Literals

- null
- true, false

### Numbers

- Integers (123, -42)
- Floats (3.14, 0.5)

### Strings

- Quoted strings
- Escape sequences: \", \\, \n, \t, \r

### Arrays

[1, true, "hello", 3.14]

### Objects

{
"a": 1,
"b": [true, null]
}

Object keys must be quoted (RFC compliant).

### Whitespace

Whitespace is fully tolerated between tokens.

### Validation

- Trailing garbage is rejected
- Invalid syntax produces structured errors

---

## Explicit Non-Goals

The following were intentionally excluded to keep the core ideas clear:

- Unicode escapes (\\uXXXX)
- Scientific notation (1e10)
- Location-aware error reporting
- Streaming or incremental input

Each of these would be a natural next step, not a conceptual leap.

---

## Running the Parser

cabal run

This runs a small built-in test harness. All included tests are expected to pass.

---

## What This Demonstrates

- Applicative parsing in practice
- How grammars map to ASTs
- Why JSON does not require monadic parsing
- How error handling evolves from Maybe to Either
- How to build language tooling without magic

This code can serve as a learning reference, a DSL foundation, or the front-end of a compiler or interpreter.

---

## Credits

This project was strongly inspired by educational content from Tsoding.

Pretty much ripped it from a homie

So credit to him

https://www.youtube.com/watch?v=N9RUqGYuGfw

Just thought it would be fun to mess with

---

## Final Note

This parser exists at a sweet spot.

Small enough to understand completely.  
Big enough to be real.

As a capstone, it represents not just knowing Haskell, but thinking like a language designer.

If you understand this code, you are no longer just using languages — you are capable of creating them.
