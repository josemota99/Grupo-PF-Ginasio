-- | Funções genéricas de ordem superior, reutilizadas pelos outros módulos.
--
-- Nenhuma destas funções conhece o domínio do ginásio: recebem como
-- argumento as funções que dizem /o que/ comparar, contar ou somar.
module Util
  ( -- * Ordenação
    ordenarPor
  , ordenarPorChave
    -- * Agregação
  , contarSe
  , somarPor
  , atualizarSe
  , repetidos
    -- * Texto
  , normalizarTexto
  , aparar
    -- * Either / Maybe
  , exigir
  , maybeParaEither
  ) where

import Data.Char (isSpace, toLower)
import Data.List (dropWhileEnd)
import Data.Maybe (fromMaybe)
import Data.Ord (comparing)

-- | Merge sort recursivo e estável, parametrizado pela função de comparação.
--
-- É o exemplo de recursão "justificada" do projeto (dividir para conquistar):
-- equivale a 'Data.List.sortBy', mas foi implementado para treinar recursão.
-- Por ser estável, elementos iguais mantêm a ordem original (útil em rankings
-- com empates).
ordenarPor :: (a -> a -> Ordering) -> [a] -> [a]
ordenarPor _   []  = []
ordenarPor _   [x] = [x]
ordenarPor cmp xs  = fundir (ordenarPor cmp esq) (ordenarPor cmp dir)
  where
    (esq, dir) = splitAt (length xs `div` 2) xs

    fundir [] ys = ys
    fundir as [] = as
    fundir (a : as) (b : bs)
      | cmp b a == LT = b : fundir (a : as) bs
      | otherwise     = a : fundir as (b : bs)

-- | Ordena pela chave calculada por uma função (ex.: @ordenarPorChave membroNome@).
ordenarPorChave :: Ord b => (a -> b) -> [a] -> [a]
ordenarPorChave f = ordenarPor (comparing f)

-- | Quantos elementos satisfazem o predicado.
contarSe :: (a -> Bool) -> [a] -> Int
contarSe p = length . filter p

-- | Soma o valor que a função extrai de cada elemento (fold).
somarPor :: (a -> Int) -> [a] -> Int
somarPor f = foldr ((+) . f) 0

-- | Aplica @f@ apenas aos elementos que satisfazem @p@; os outros ficam iguais.
atualizarSe :: (a -> Bool) -> (a -> a) -> [a] -> [a]
atualizarSe p f = map (\x -> if p x then f x else x)

-- | Elementos que aparecem mais do que uma vez (cada um listado uma só vez).
repetidos :: Eq a => [a] -> [a]
repetidos [] = []
repetidos (x : xs)
  | x `elem` xs && x `notElem` resto = x : resto
  | otherwise                        = resto
  where
    resto = repetidos xs

-- | Minúsculas e sem acentos: usado como chave de ordenação de nomes, para
-- que "Álvaro" fique antes de "Bruno" e "ana" antes de "Zé".
normalizarTexto :: String -> String
normalizarTexto = map (semAcento . toLower)
  where
    semAcento c = fromMaybe c (lookup c tabela)
    tabela      = zip "áàâãäéèêëíìîïóòôõöúùûüç" "aaaaaeeeeiiiiooooouuuuc"

-- | Remove espaços no início e no fim.
aparar :: String -> String
aparar = dropWhileEnd isSpace . dropWhile isSpace

-- | Transforma uma condição num passo de validação: @Right ()@ se for
-- verdadeira, @Left erro@ caso contrário. Pensado para ser usado em blocos
-- @do@ sobre 'Either'.
exigir :: Bool -> e -> Either e ()
exigir True  _ = Right ()
exigir False e = Left e

-- | Converte uma pesquisa ('Maybe') num resultado com erro ('Either').
maybeParaEither :: e -> Maybe a -> Either e a
maybeParaEither e = maybe (Left e) Right
