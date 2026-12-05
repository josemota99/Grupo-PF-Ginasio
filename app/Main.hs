-- | Demonstração da Fase 2.
--
-- Este é o único módulo com IO: toda a lógica está em 'Domain' e
-- 'Estatisticas', e o texto é construído (de forma pura) em 'Relatorio'.
-- Aqui apenas se escolhem os relatórios e se imprimem as linhas.
module Main (main) where

import System.IO (hSetEncoding, stdout, utf8)

import Relatorio
import SampleData

main :: IO ()
main = do
  hSetEncoding stdout utf8
  let g                    = ginasioExemplo
      (linhasLote, gFinal) = relatorioLote g operacoesExemplo
  mapM_ imprimir
    [ titulo "Validação dos dados"
    , relatorioValidacao "Ginásio de exemplo" g
    , relatorioValidacao "Ginásio inconsistente" ginasioInconsistente

    , titulo "Membros (ordenados por nome)"
    , relatorioMembros g

    , titulo "Estatísticas"
    , relatorioContagens g

    , titulo "Horário semanal"
    , relatorioHorario g

    , titulo "Ocupação"
    , relatorioOcupacao g

    , titulo "Tentativas de inscrição"
    , relatorioTentativas g tentativasExemplo

    , titulo "Pagamentos"
    , relatorioPagamentos 10 2026 g
    , [""]
    , relatorioPagamentos 11 2026 g

    , titulo "Lote de operações (aplicadas em sequência)"
    , linhasLote

    , titulo "Depois do lote"
    , relatorioHorario gFinal
    , [""]
    , relatorioPagamentos 10 2026 gFinal
    , [""]
    , relatorioValidacao "Ginásio final" gFinal
    ]
  where
    imprimir = mapM_ putStrLn
