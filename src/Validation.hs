-- | Validação de valores isolados e da consistência de um 'Ginasio' inteiro.
--
-- Os validadores devolvem @Either Erro a@: 'Right' com o valor (já limpo)
-- ou 'Left' com o motivo. Na Fase 3 serão usados para validar os dados lidos
-- de ficheiros antes de entrarem no núcleo funcional.
module Validation
  ( -- * Valores isolados
    validarNome
  , validarData
  , validarMes
  , validarHora
  , validarCapacidade
  , anoBissexto
  , diasNoMes
    -- * Consistência global
  , validarGinasio
  ) where

import Data.Char (isAlpha)
import Data.Either (lefts)
import Data.List (find)

import Model
import Util (aparar, repetidos)

-- | Nome não vazio, só com letras (acentuadas incluídas), espaços, hífen,
-- apóstrofo ou ponto. Devolve o nome sem espaços nas pontas.
validarNome :: String -> Either Erro String
validarNome nome
  | null limpo             = Left (NomeInvalido nome)
  | not (all valido limpo) = Left (NomeInvalido nome)
  | otherwise              = Right limpo
  where
    limpo    = aparar nome
    valido c = isAlpha c || c `elem` " -'."

anoBissexto :: Int -> Bool
anoBissexto a = (a `mod` 4 == 0 && a `mod` 100 /= 0) || a `mod` 400 == 0

-- | Número de dias de um mês (0 se o mês não existir).
diasNoMes :: Int -> Int -> Int
diasNoMes a m
  | m == 2                  = if anoBissexto a then 29 else 28
  | m `elem` [4, 6, 9, 11]  = 30
  | m >= 1 && m <= 12       = 31
  | otherwise               = 0

validarData :: Data -> Either Erro Data
validarData d
  | dataAno d < 1900 || dataAno d > 2100         = Left (DataInvalida d)
  | dataMes d < 1 || dataMes d > 12              = Left (DataInvalida d)
  | dataDia d < 1 || dataDia d > diasNoMes (dataAno d) (dataMes d)
                                                 = Left (DataInvalida d)
  | otherwise                                    = Right d

validarMes :: Int -> Either Erro Int
validarMes m
  | m >= 1 && m <= 12 = Right m
  | otherwise         = Left (MesInvalido m)

validarHora :: Int -> Either Erro Int
validarHora h
  | h >= 0 && h <= 23 = Right h
  | otherwise         = Left (HoraInvalida h)

validarCapacidade :: Int -> Either Erro Int
validarCapacidade c
  | c >= 1    = Right c
  | otherwise = Left (CapacidadeInvalida c)

-- | Lista todos os problemas de consistência de um ginásio (lista vazia =
-- dados consistentes). Ao contrário das operações, não pára no primeiro
-- erro: junta-os todos, para poderem ser mostrados de uma vez.
validarGinasio :: Ginasio -> [Erro]
validarGinasio g = concat
  [ map (IdRepetido "membro")    (repetidos (map membroId (membros g)))
  , map (IdRepetido "instrutor") (repetidos (map instrutorId (instrutores g)))
  , map (IdRepetido "aula")      (repetidos (map aulaId (aulas g)))
  , lefts (map (validarNome . membroNome) (membros g))
  , lefts (map (validarData . membroDesde) (membros g))
  , concatMap validarAula (aulas g)
  , [ MembroInexistente (inscMembro i) | i <- inscricoes g, not (existeMembro (inscMembro i)) ]
  , [ AulaInexistente (inscAula i)     | i <- inscricoes g, not (existeAula (inscAula i)) ]
  , [ MembroInexistente (pagMembro p)  | p <- pagamentos g, not (existeMembro (pagMembro p)) ]
  , lefts (map (validarMes . pagMes) (pagamentos g))
  ]
  where
    existeMembro i = any ((== i) . membroId) (membros g)
    existeAula i   = any ((== i) . aulaId) (aulas g)

    validarAula a = lefts [ () <$ validarHora (aulaHora a)
                          , () <$ validarCapacidade (aulaCapacidade a) ]
                    ++ validarInstrutorDa a

    validarInstrutorDa a =
      case find ((== aulaInstrutor a) . instrutorId) (instrutores g) of
        Nothing -> [InstrutorInexistente (aulaInstrutor a)]
        Just i
          | aulaModalidade a `elem` instrutorEspecialidades i -> []
          | otherwise -> [InstrutorSemEspecialidade (instrutorId i) (aulaModalidade a)]
