-- | Estatísticas, rankings e indicadores financeiros.
--
-- Cada função é um /pipeline/: filtrar os dados relevantes, transformá-los
-- com 'map' e agregá-los com um fold ou ordená-los.
module Estatisticas
  ( -- * Pagamentos e receitas
    totalPagamentos
  , receitaDoMes
  , receitaPrevista
  , membrosEmDivida
  , valorEmDivida
  , taxaCobranca
  , historicoPagamentos
    -- * Membros
  , contagemPorPlano
  , contagemPorEstado
  , membrosSemAulas
    -- * Aulas e instrutores
  , taxaOcupacao
  , rankingOcupacao
  , popularidadeModalidades
  , cargaInstrutores
  ) where

import Data.Ord (Down (..), comparing)

import Domain
import Model
import Util

-- ---------------------------------------------------------------------------
-- Pagamentos e receitas
-- ---------------------------------------------------------------------------

totalPagamentos :: [Pagamento] -> Centimos
totalPagamentos = somarPor pagValor

-- | Total recebido num determinado mês/ano.
receitaDoMes :: Int -> Int -> [Pagamento] -> Centimos
receitaDoMes mes ano = somarPor pagValor . filter (\p -> pagMes p == mes && pagAno p == ano)

-- | Receita esperada num mês: o que já foi recebido mais o que os membros
-- ativos ainda devem desse mês. Assim garante-se sempre
-- @recebida + em dívida == prevista@, mesmo que entretanto algum membro
-- tenha mudado de plano ou de estado. (Corrige a Fase 1, que somava a
-- mensalidade de todos os ativos, incluindo quem só entrou depois.)
receitaPrevista :: Int -> Int -> Ginasio -> Centimos
receitaPrevista mes ano g = receitaDoMes mes ano (pagamentos g) + valorEmDivida mes ano g

-- | Membros ativos que já eram membros nesse mês e ainda não pagaram.
membrosEmDivida :: Int -> Int -> Ginasio -> [Membro]
membrosEmDivida mes ano g = filter deve (membrosAtivos (membros g))
  where
    deve m = jaEraMembro mes ano m
          && not (temPagamento (membroId m) mes ano (pagamentos g))

-- | Soma das mensalidades em falta nesse mês.
valorEmDivida :: Int -> Int -> Ginasio -> Centimos
valorEmDivida mes ano = somarPor (precoMensal . membroPlano) . membrosEmDivida mes ano

-- | Fração da receita prevista que já foi cobrada (entre 0 e 1).
-- 'Nothing' quando não há receita prevista (evita dividir por zero).
taxaCobranca :: Int -> Int -> Ginasio -> Maybe Double
taxaCobranca mes ano g
  | prevista == 0 = Nothing
  | otherwise     = Just (fromIntegral recebida / fromIntegral prevista)
  where
    prevista = receitaPrevista mes ano g
    recebida = receitaDoMes mes ano (pagamentos g)

-- | Pagamentos de um membro, do mais antigo para o mais recente.
historicoPagamentos :: Id -> [Pagamento] -> [Pagamento]
historicoPagamentos m =
  ordenarPorChave (\p -> (pagAno p, pagMes p)) . filter ((== m) . pagMembro)

-- ---------------------------------------------------------------------------
-- Membros
-- ---------------------------------------------------------------------------

-- | Número de membros ativos em cada plano (todos os planos aparecem).
contagemPorPlano :: [Membro] -> [(Plano, Int)]
contagemPorPlano ms =
  map (\p -> (p, length (membrosDoPlano p ms))) [minBound .. maxBound]

-- | Número de membros em cada estado (todos os estados aparecem).
contagemPorEstado :: [Membro] -> [(Estado, Int)]
contagemPorEstado ms =
  map (\e -> (e, length (membrosComEstado e ms))) [minBound .. maxBound]

-- | Membros ativos que não estão inscritos em nenhuma aula.
membrosSemAulas :: Ginasio -> [Membro]
membrosSemAulas g = filter (null . (`aulasDoMembro` g) . membroId) (membrosAtivos (membros g))

-- ---------------------------------------------------------------------------
-- Aulas e instrutores
-- ---------------------------------------------------------------------------

-- | Fração dos lugares ocupados (entre 0 e 1). 'Nothing' se a capacidade
-- não for positiva (dados inválidos).
taxaOcupacao :: [Inscricao] -> Aula -> Maybe Double
taxaOcupacao is a
  | aulaCapacidade a <= 0 = Nothing
  | otherwise = Just (fromIntegral (lugaresOcupados (aulaId a) is)
                        / fromIntegral (aulaCapacidade a))

-- | Aulas da mais cheia para a mais vazia, pela taxa de ocupação (com o nº
-- de inscritos). Em caso de empate mantém-se a ordem original, porque a
-- ordenação é estável.
rankingOcupacao :: Ginasio -> [(Aula, Int)]
rankingOcupacao g =
  map (\a -> (a, lugaresOcupados (aulaId a) (inscricoes g)))
    . ordenarPor (comparing (Down . taxaOcupacao (inscricoes g)))
    $ aulas g

-- | Total de inscritos por modalidade, da mais procurada para a menos.
popularidadeModalidades :: Ginasio -> [(Modalidade, Int)]
popularidadeModalidades g =
  ordenarPorChave (Down . snd)
    . map (\m -> (m, inscritosEm m))
    $ [minBound .. maxBound]
  where
    inscritosEm m = somarPor ((`lugaresOcupados` inscricoes g) . aulaId)
                             (aulasDaModalidade m (aulas g))

-- | Número de aulas semanais de cada instrutor, por ordem decrescente.
cargaInstrutores :: Ginasio -> [(Instrutor, Int)]
cargaInstrutores g =
  ordenarPorChave (Down . snd)
    . map (\i -> (i, length (aulasDoInstrutor (instrutorId i) (aulas g))))
    $ instrutores g
