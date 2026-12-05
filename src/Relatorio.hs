-- | Relatórios em texto, construídos de forma /pura/: cada função devolve as
-- linhas a mostrar (@[String]@) e não faz IO. O 'Main' limita-se a
-- imprimi-las — na Fase 3 as mesmas linhas poderão ser gravadas em ficheiro.
module Relatorio
  ( titulo
  , relatorioValidacao
  , relatorioMembros
  , relatorioContagens
  , relatorioHorario
  , relatorioOcupacao
  , relatorioTentativas
  , relatorioLote
  , relatorioPagamentos
  ) where

import Data.Either (isRight)

import Domain
import Estatisticas
import Format
import Model
import Validation (validarGinasio)

titulo :: String -> [String]
titulo t = ["", "=== " ++ t ++ " ==="]

indentar :: [String] -> [String]
indentar = map ("  " ++)

-- | Resultado da verificação de consistência dos dados.
relatorioValidacao :: String -> Ginasio -> [String]
relatorioValidacao nome g =
  case validarGinasio g of
    []     -> [nome ++ ": dados consistentes"]
    erros  -> (nome ++ ": " ++ quantidade (length erros) "problema" "problemas")
                : indentar (map descreverErro erros)

relatorioMembros :: Ginasio -> [String]
relatorioMembros = map descreverMembro . ordenarPorNome . membros

relatorioContagens :: Ginasio -> [String]
relatorioContagens g =
  ("Membros ativos: " ++ show (length (membrosAtivos ms)))
    : map linhaPlano (contagemPorPlano ms)
    ++ ["Por estado: " ++ juntar (map linhaEstado (contagemPorEstado ms))]
    ++ ["Ativos sem aulas: " ++ juntar (map membroNome (membrosSemAulas g))]
  where
    ms = membros g
    linhaPlano (p, n)  = "  " ++ descreverPlano p ++ ": " ++ show n
    linhaEstado (e, n) = descreverEstado e ++ " " ++ show n

relatorioHorario :: Ginasio -> [String]
relatorioHorario g = concatMap dia (horarioSemanal (aulas g))
  where
    dia (d, as) = descreverDia d : indentar (map (descreverAula g) as)

relatorioOcupacao :: Ginasio -> [String]
relatorioOcupacao g =
  "Aulas por ocupação:"
    : indentar (map linhaAula (rankingOcupacao g))
    ++ ["Modalidades mais procuradas:"]
    ++ indentar (map linhaModalidade (filter ((> 0) . snd) (popularidadeModalidades g)))
    ++ ["Aulas por instrutor:"]
    ++ indentar (map linhaInstrutor (cargaInstrutores g))
  where
    linhaAula (a, n) =
      descreverModalidade (aulaModalidade a) ++ " " ++ descreverDia (aulaDia a)
        ++ " — " ++ show n ++ "/" ++ show (aulaCapacidade a)
        ++ maybe "" (\t -> " (" ++ formatarPercentagem t ++ ")") (taxaOcupacao (inscricoes g) a)
    linhaModalidade (m, n) = descreverModalidade m ++ ": " ++ quantidade n "inscrito" "inscritos"
    linhaInstrutor (i, n)  = instrutorNome i ++ ": " ++ quantidade n "aula" "aulas"

-- | Tenta cada operação sobre o mesmo ginásio inicial e mostra o resultado.
relatorioTentativas :: Ginasio -> [(String, Operacao)] -> [String]
relatorioTentativas g = map tentar
  where
    tentar (desc, op) = desc ++ ": " ++ either (("recusada — " ++) . descreverErro)
                                               (const "aceite")
                                               (aplicar op g)

-- | Aplica um lote de operações em sequência e mostra o que aconteceu a cada uma.
relatorioLote :: Ginasio -> [Operacao] -> ([String], Ginasio)
relatorioLote g ops = (linhas, gFinal)
  where
    (gFinal, resultados) = aplicarLote ops g
    aceites = length (filter (isRight . snd) resultados)
    linhas  = map linha resultados
           ++ [ "", show aceites ++ " de " ++ show (length ops) ++ " operações aceites" ]
    linha (op, Right ()) = "[ok]    " ++ descreverOperacao op
    linha (op, Left e)   = "[erro]  " ++ descreverOperacao op ++ " — " ++ descreverErro e

relatorioPagamentos :: Int -> Int -> Ginasio -> [String]
relatorioPagamentos mes ano g =
  [ "Mês:              " ++ descreverMes mes ano
  , "Receita recebida: " ++ formatarEuros (receitaDoMes mes ano (pagamentos g))
  , "Receita prevista: " ++ formatarEuros (receitaPrevista mes ano g)
  , "Em dívida:        " ++ formatarEuros (valorEmDivida mes ano g)
  , "Taxa de cobrança: " ++ maybe "sem receita prevista" formatarPercentagem (taxaCobranca mes ano g)
  , "Membros em dívida:"
  ]
  ++ case membrosEmDivida mes ano g of
       []  -> ["  (nenhum)"]
       ms  -> indentar (map descreverMembro ms)

juntar :: [String] -> String
juntar []       = "(nenhum)"
juntar [x]      = x
juntar (x : xs) = x ++ ", " ++ juntar xs
