module Main where

import Data.Char
import Control.Applicative

--------------------------------------------------------------------------------
-- Parse errors
--------------------------------------------------------------------------------

-- | A simple error type for parse failures.
--   We keep it minimal and human-readable.
data ParseError
  = ParseError String
  deriving (Show, Eq)

--------------------------------------------------------------------------------
-- JSON AST (semantic layer)
--------------------------------------------------------------------------------

-- | Semantic representation of JSON values.
--   Numbers are represented as Double to support
--   both integers and floating-point values.
data JsonValue
  = JsonNull
  | JsonBool Bool
  | JsonNumber Double
  | JsonString String
  | JsonArray [JsonValue]
  | JsonObject [(String, JsonValue)]
  deriving (Show, Eq)

--------------------------------------------------------------------------------
-- Parser core
--------------------------------------------------------------------------------

-- | A parser consumes a String and either:
--   - fails with a ParseError
--   - succeeds with (remaining input, parsed value)
newtype Parser a = Parser
  { runParser :: String -> Either ParseError (String, a)
  }

--------------------------------------------------------------------------------
-- Functor instance
--------------------------------------------------------------------------------

-- | Allows mapping over parser results without
--   changing how input is consumed.
instance Functor Parser where
  fmap f (Parser p) =
    Parser $ \input -> do
      (rest, x) <- p input
      Right (rest, f x)

--------------------------------------------------------------------------------
-- Applicative instance
--------------------------------------------------------------------------------

-- | Applicative enables sequencing independent parsers.
--   This is the core abstraction for grammar construction.
instance Applicative Parser where
  pure x =
    Parser $ \input -> Right (input, x)

  (Parser pf) <*> (Parser pa) =
    Parser $ \input -> do
      (rest1, f) <- pf input
      (rest2, a) <- pa rest1
      Right (rest2, f a)

--------------------------------------------------------------------------------
-- Alternative instance
--------------------------------------------------------------------------------

-- | Alternative provides:
--   - failure
--   - choice (<|>)
instance Alternative Parser where
  empty =
    Parser $ \_ -> Left (ParseError "parser failed")

  (Parser p1) <|> (Parser p2) =
    Parser $ \input ->
      case p1 input of
        Right ok -> Right ok
        Left _  -> p2 input

--------------------------------------------------------------------------------
-- Primitive parsers
--------------------------------------------------------------------------------

-- | Explicit failure with a message.
failP :: String -> Parser a
failP msg =
  Parser $ \_ -> Left (ParseError msg)

-- | Parse a specific character.
charP :: Char -> Parser Char
charP expected =
  Parser $ \input ->
    case input of
      (c:cs)
        | c == expected -> Right (cs, c)
        | otherwise    -> Left (ParseError ("expected '" ++ [expected] ++ "'"))
      [] -> Left (ParseError "unexpected end of input")

-- | Parse a character satisfying a predicate.
satisfy :: (Char -> Bool) -> String -> Parser Char
satisfy predicate err =
  Parser $ \input ->
    case input of
      (c:cs)
        | predicate c -> Right (cs, c)
        | otherwise   -> Left (ParseError err)
      [] -> Left (ParseError "unexpected end of input")

-- | Parse an exact string.
stringP :: String -> Parser String
stringP = traverse charP

-- | Consume zero or more characters matching a predicate.
spanP :: (Char -> Bool) -> Parser String
spanP predicate =
  Parser $ \input ->
    let (tok, rest) = span predicate input
    in Right (rest, tok)

-- | Require at least one character.
notNull :: Parser String -> String -> Parser String
notNull (Parser p) err =
  Parser $ \input -> do
    (rest, xs) <- p input
    if null xs
      then Left (ParseError err)
      else Right (rest, xs)

--------------------------------------------------------------------------------
-- Whitespace
--------------------------------------------------------------------------------

-- | Parse zero or more whitespace characters.
ws :: Parser String
ws = spanP isSpace

--------------------------------------------------------------------------------
-- JSON literals
--------------------------------------------------------------------------------

jsonNull :: Parser JsonValue
jsonNull = JsonNull <$ stringP "null"

jsonBool :: Parser JsonValue
jsonBool =
      JsonBool True  <$ stringP "true"
  <|> JsonBool False <$ stringP "false"

--------------------------------------------------------------------------------
-- Numbers (integers + floats)
--------------------------------------------------------------------------------

-- | Parse a JSON number.
--   Grammar (simplified):
--
--     [-]? digits [ '.' digits ]?
jsonNumber :: Parser JsonValue
jsonNumber =
  JsonNumber . read <$> numberString
  where
    numberString =
      (++) <$> sign <*> mantissa

    sign =
      maybe "" id <$> optional (stringP "-")

    mantissa =
      (++) <$> digits <*> fraction

    digits =
      notNull (spanP isDigit) "expected digits"

    fraction =
      maybe "" id <$> optional
        ((:) <$> charP '.' <*> notNull (spanP isDigit) "expected digits after '.'")

--------------------------------------------------------------------------------
-- Strings with escape sequences
--------------------------------------------------------------------------------

-- | Parse an escaped character.
escapeChar :: Parser Char
escapeChar =
  charP '\\' *> escaped
  where
    escaped =
          charP '"'  *> pure '"'
      <|> charP '\\' *> pure '\\'
      <|> charP 'n'  *> pure '\n'
      <|> charP 't'  *> pure '\t'
      <|> charP 'r'  *> pure '\r'
      <|> failP "invalid escape sequence"

-- | Parse a normal (non-escaped) string character.
stringChar :: Parser Char
stringChar =
  satisfy (\c -> c /= '"' && c /= '\\') "invalid string character"

-- | Parse the contents of a JSON string.
stringLiteral :: Parser String
stringLiteral = many (escapeChar <|> stringChar)

-- | Parse a JSON string.
jsonString :: Parser JsonValue
jsonString =
  JsonString <$> (charP '"' *> stringLiteral <* charP '"')

--------------------------------------------------------------------------------
-- Combinators
--------------------------------------------------------------------------------

-- | Parse zero or more elements separated by a separator.
sepBy :: Parser sep -> Parser a -> Parser [a]
sepBy sep element =
      (:) <$> element <*> many (sep *> element)
  <|> pure []

--------------------------------------------------------------------------------
-- Arrays
--------------------------------------------------------------------------------

jsonArray :: Parser JsonValue
jsonArray =
  JsonArray <$>
    ( charP '['
      *> ws
      *> sepBy (ws *> charP ',' <* ws) jsonValue
      <* ws
      <* charP ']'
    )

--------------------------------------------------------------------------------
-- Objects
--------------------------------------------------------------------------------

jsonObject :: Parser JsonValue
jsonObject =
  JsonObject <$>
    ( charP '{'
      *> ws
      *> sepBy (ws *> charP ',' <* ws) pair
      <* ws
      <* charP '}'
    )
  where
    pair =
      liftA2 (,)
        (charP '"' *> stringLiteral <* charP '"' <* ws <* charP ':' <* ws)
        jsonValue

--------------------------------------------------------------------------------
-- JSON value (root grammar)
--------------------------------------------------------------------------------

jsonValue :: Parser JsonValue
jsonValue =
      jsonNull
  <|> jsonBool
  <|> jsonNumber
  <|> jsonString
  <|> jsonArray
  <|> jsonObject

--------------------------------------------------------------------------------
-- End-of-input enforcement
--------------------------------------------------------------------------------

eof :: Parser ()
eof =
  Parser $ \input ->
    case input of
      "" -> Right ("", ())
      _  -> Left (ParseError "trailing input")

parseJson :: String -> Either ParseError JsonValue
parseJson input = do
  (_, value) <- runParser (ws *> jsonValue <* ws <* eof) input
  Right value

--------------------------------------------------------------------------------
-- Tests (all expected to PASS)
--------------------------------------------------------------------------------

test :: String -> IO ()
test s =
  case parseJson s of
    Right v ->
      putStrLn $ "[PASS] " ++ s ++ " ⇒ " ++ show v
    Left e  ->
      putStrLn $ "[FAIL] " ++ s ++ " ⇒ " ++ show e

--------------------------------------------------------------------------------
-- Main
--------------------------------------------------------------------------------

main :: IO ()
main = do
  test "null"
  test "true"
  test "false"
  test "123"
  test "-42"
  test "3.14"
  test "\"hello\""
  test "\"line\\nbreak\""
  test "[1, 2.5, false]"
  test "{\"a\": 1, \"b\": [true, null]}"

