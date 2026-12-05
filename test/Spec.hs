-- | Testes das funções puras.
--
-- Sem dependências externas: cada teste é um par (descrição, resultado).
-- Estão organizados por módulo e, dentro de cada grupo, cobrem casos
-- normais, casos limite e situações de erro.
module Main (main) where

import System.Exit (exitFailure, exitSuccess)
import System.IO (hSetEncoding, stdout, utf8)

import Domain
import Estatisticas
import Format
import Model
import Relatorio
import SampleData
import Util
import Validation

type Teste = (String, Bool)

main :: IO ()
main = do
  hSetEncoding stdout utf8
  let falhados = [d | (d, ok) <- testes, not ok]
  mapM_ (\(d, ok) -> putStrLn ((if ok then "  [ok]    " else "  [FALHA] ") ++ d)) testes
  putStrLn ""
  putStrLn (show (length testes - length falhados) ++ "/" ++ show (length testes) ++ " testes passaram")
  if null falhados then exitSuccess else exitFailure

testes :: [Teste]
testes = concat
  [ testesUtil, testesValidacao, testesPlanos, testesPesquisa, testesConsultas
  , testesAdicionar, testesInscricoes, testesEstadoPlano, testesPagamentos
  , testesLote, testesEstatisticas, testesFormat, testesRelatorio ]

-- ---------------------------------------------------------------------------
-- Auxiliares
-- ---------------------------------------------------------------------------

g :: Ginasio
g = ginasioExemplo

vazio :: Ginasio
vazio = Ginasio [] [] [] [] []

-- | Ginásio depois de aplicar o lote de operações de exemplo.
gLote :: Ginasio
gLote = fst (aplicarLote operacoesExemplo g)

-- | Verifica uma propriedade de um resultado 'Right'; um 'Left' falha o teste.
seCorrer :: Either Erro Ginasio -> (Ginasio -> Bool) -> Bool
seCorrer r p = either (const False) p r

aproximado :: Double -> Double -> Bool
aproximado x y = abs (x - y) < 1e-9

idsDe :: [Membro] -> [Id]
idsDe = map membroId

-- ---------------------------------------------------------------------------
-- Util
-- ---------------------------------------------------------------------------

testesUtil :: [Teste]
testesUtil =
  [ ("ordenarPor ordena números", ordenarPor compare [5, 3, 9, 1, 3 :: Int] == [1, 3, 3, 5, 9])
  , ("ordenarPor lista vazia", null (ordenarPor compare ([] :: [Int])))
  , ("ordenarPor um elemento", ordenarPor compare [7 :: Int] == [7])
  , ("ordenarPor é estável (empates mantêm a ordem)",
      ordenarPorChave fst [(2, 'a'), (1, 'b'), (2, 'c'), (1, 'd') :: (Int, Char)]
        == [(1, 'b'), (1, 'd'), (2, 'a'), (2, 'c')])
  , ("contarSe pares", contarSe even [1 .. 10 :: Int] == 5)
  , ("somarPor em lista vazia = 0", somarPor id ([] :: [Int]) == 0)
  , ("atualizarSe só altera os que satisfazem", atualizarSe even (* 10) [1, 2, 3, 4 :: Int] == [1, 20, 3, 40])
  , ("repetidos lista cada repetido uma vez", repetidos [1, 2, 1, 3, 2, 1 :: Int] == [2, 1])
  , ("repetidos sem repetições", null (repetidos [1, 2, 3 :: Int]))
  , ("normalizarTexto tira acentos e maiúsculas", normalizarTexto "ÁlvAro Çé" == "alvaro ce")
  , ("aparar tira espaços das pontas", aparar "  Ana Ribeiro  " == "Ana Ribeiro")
  , ("exigir verdadeiro -> Right", exigir True 'x' == Right ())
  , ("exigir falso -> Left", exigir False 'x' == Left 'x')
  , ("maybeParaEither Nothing -> Left", maybeParaEither 'e' (Nothing :: Maybe Int) == Left 'e')
  ]

-- ---------------------------------------------------------------------------
-- Validation
-- ---------------------------------------------------------------------------

testesValidacao :: [Teste]
testesValidacao =
  [ ("validarNome apara espaços", validarNome "  Ana  " == Right "Ana")
  , ("validarNome aceita hífen e apóstrofo", validarNome "Anne-Marie O'Neil" == Right "Anne-Marie O'Neil")
  , ("validarNome aceita acentos", validarNome "Inês Araújo" == Right "Inês Araújo")
  , ("validarNome vazio -> erro", validarNome "" == Left (NomeInvalido ""))
  , ("validarNome só espaços -> erro", validarNome "   " == Left (NomeInvalido "   "))
  , ("validarNome com dígitos -> erro", validarNome "R2-D2" == Left (NomeInvalido "R2-D2"))
  , ("anos bissextos (2024, 2000 sim; 1900, 2026 não)",
      map anoBissexto [2024, 2000, 1900, 2026] == [True, True, False, False])
  , ("29/02/2024 é válida (bissexto)", validarData (Data 2024 2 29) == Right (Data 2024 2 29))
  , ("29/02/2026 é inválida", validarData (Data 2026 2 29) == Left (DataInvalida (Data 2026 2 29)))
  , ("31/04 é inválida", validarData (Data 2026 4 31) == Left (DataInvalida (Data 2026 4 31)))
  , ("31/12 é válida (limite)", validarData (Data 2026 12 31) == Right (Data 2026 12 31))
  , ("dia 0 e mês 13 inválidos",
      validarData (Data 2026 1 0) == Left (DataInvalida (Data 2026 1 0))
        && validarData (Data 2026 13 1) == Left (DataInvalida (Data 2026 13 1)))
  , ("validarMes: 1 e 12 ok, 0 e 13 não",
      validarMes 1 == Right 1 && validarMes 12 == Right 12
        && validarMes 0 == Left (MesInvalido 0) && validarMes 13 == Left (MesInvalido 13))
  , ("validarHora: 0 e 23 ok, -1 e 24 não",
      validarHora 0 == Right 0 && validarHora 23 == Right 23
        && validarHora (-1) == Left (HoraInvalida (-1)) && validarHora 24 == Left (HoraInvalida 24))
  , ("validarCapacidade: 1 ok, 0 não",
      validarCapacidade 1 == Right 1 && validarCapacidade 0 == Left (CapacidadeInvalida 0))
  , ("ginásio de exemplo é consistente", null (validarGinasio g))
  , ("ginásio vazio é consistente", null (validarGinasio vazio))
  , ("ginásio inconsistente tem 11 problemas", length (validarGinasio ginasioInconsistente) == 11)
  , ("deteta id repetido", IdRepetido "membro" 1 `elem` validarGinasio ginasioInconsistente)
  , ("deteta instrutor inexistente", InstrutorInexistente 7 `elem` validarGinasio ginasioInconsistente)
  , ("deteta instrutor sem especialidade",
      InstrutorSemEspecialidade 1 Yoga `elem` validarGinasio ginasioInconsistente)
  , ("deteta inscrição com aula inexistente", AulaInexistente 9 `elem` validarGinasio ginasioInconsistente)
  , ("deteta pagamento de membro inexistente", MembroInexistente 5 `elem` validarGinasio ginasioInconsistente)
  ]

-- ---------------------------------------------------------------------------
-- Domain
-- ---------------------------------------------------------------------------

testesPlanos :: [Teste]
testesPlanos =
  [ ("precoMensal Basico = 2000",    precoMensal Basico == 2000)
  , ("precoMensal Premium = 4500",   precoMensal Premium == 4500)
  , ("Premium permite todas as modalidades", all (planoPermite Premium) [minBound .. maxBound])
  , ("Standard permite tudo menos CrossTraining",
      filter (not . planoPermite Standard) [minBound .. maxBound] == [CrossTraining])
  , ("Básico só permite Musculação",
      filter (planoPermite Basico) [minBound .. maxBound] == [Musculacao])
  ]

testesPesquisa :: [Teste]
testesPesquisa =
  [ ("procurarMembro encontra o membro 3", fmap membroNome (procurarMembro 3 (membros g)) == Just "Carla Mendes")
  , ("procurarMembro id inexistente -> Nothing", procurarMembro 99 (membros g) == Nothing)
  , ("procurarMembro em lista vazia -> Nothing", procurarMembro 1 [] == Nothing)
  , ("procurarInstrutor 3", fmap instrutorNome (procurarInstrutor 3 (instrutores g)) == Just "Sofia Teixeira")
  , ("obterMembro inexistente -> Left", fmap membroId (obterMembro 99 g) == Left (MembroInexistente 99))
  , ("obterAula inexistente -> Left", fmap aulaId (obterAula 99 g) == Left (AulaInexistente 99))
  , ("obterInstrutor existente -> Right", fmap instrutorId (obterInstrutor 2 g) == Right 2)
  , ("proximoId de lista vazia = 1", proximoId membroId [] == 1)
  , ("proximoId membros = 10", proximoId membroId (membros g) == 10)
  , ("proximoId aulas = 8", proximoId aulaId (aulas g) == 8)
  ]

testesConsultas :: [Teste]
testesConsultas =
  [ ("7 membros ativos", length (membrosAtivos (membros g)) == 7)
  , ("membrosAtivos [] = []", null (membrosAtivos []))
  , ("membrosDoPlano Premium -> 1, 5, 9", idsDe (membrosDoPlano Premium (membros g)) == [1, 5, 9])
  , ("membrosDoPlano Standard ignora o suspenso", idsDe (membrosDoPlano Standard (membros g)) == [2, 7])
  , ("ordenarPorNome põe o Álvaro em primeiro",
      fmap membroNome (headMaybe (ordenarPorNome (membros g))) == Just "Álvaro Nunes")
  , ("ordenarPorNome ignora acentos e maiúsculas",
      map membroNome (ordenarPorNome [ membroCom "Zé", membroCom "ana", membroCom "Bruno", membroCom "Álvaro" ])
        == ["Álvaro", "ana", "Bruno", "Zé"])
  , ("ordenarPorNome [] = []", null (ordenarPorNome []))
  , ("jaEraMembro: Álvaro (31/10) conta em outubro", any (jaEraMembro 10 2026) (procurarMembro 9 (membros g)))
  , ("jaEraMembro: Hugo (03/11) não conta em outubro", not (any (jaEraMembro 10 2026) (procurarMembro 8 (membros g))))
  , ("aulasDoDia Segunda por hora -> 5 (9h), 1 (18h)", map aulaId (aulasDoDia Segunda (aulas g)) == [5, 1])
  , ("aulasDoDia Domingo -> []", null (aulasDoDia Domingo (aulas g)))
  , ("aulasDaModalidade Musculacao -> 5, 7", map aulaId (aulasDaModalidade Musculacao (aulas g)) == [5, 7])
  , ("aulasDoInstrutor 3 -> 2, 4, 6", map aulaId (aulasDoInstrutor 3 (aulas g)) == [2, 4, 6])
  , ("aulasDoMembro 5 -> 2, 3", map aulaId (aulasDoMembro 5 g) == [2, 3])
  , ("aulasDoMembro sem inscrições -> []", null (aulasDoMembro 7 g))
  , ("inscritosNaAula 1 -> 1, 2", idsDe (inscritosNaAula 1 g) == [1, 2])
  , ("horarioSemanal tem 6 dias (sem domingo)",
      map fst (horarioSemanal (aulas g)) == [Segunda, Terca, Quarta, Quinta, Sexta, Sabado])
  , ("horarioSemanal de lista vazia = []", null (horarioSemanal []))
  , ("lugaresOcupados aula 1 = 2", lugaresOcupados 1 (inscricoes g) == 2)
  , ("lugaresOcupados aula 6 = 0", lugaresOcupados 6 (inscricoes g) == 0)
  , ("lugaresLivres aula 2 = 8", maybe False ((== 8) . (`lugaresLivres` inscricoes g)) (procurarAula 2 (aulas g)))
  , ("aula 7 (capacidade 1) sem vaga", maybe False (not . (`temVaga` inscricoes g)) (procurarAula 7 (aulas g)))
  , ("estaInscrito 1 1", estaInscrito 1 1 (inscricoes g))
  , ("não está inscrito 3 1", not (estaInscrito 3 1 (inscricoes g)))
  , ("instrutor 1 ocupado segunda às 18h", instrutorOcupado 1 Segunda 18 (aulas g))
  , ("instrutor 1 livre segunda às 19h", not (instrutorOcupado 1 Segunda 19 (aulas g)))
  ]
  where
    membroCom nome = Membro 0 nome Basico Ativo (Data 2026 1 1)
    headMaybe []      = Nothing
    headMaybe (x : _) = Just x

testesAdicionar :: [Teste]
testesAdicionar =
  [ ("adicionarMembro dá id 10, estado Ativo e apara o nome",
      seCorrer (adicionarMembro "  Inês  " Premium (Data 2026 11 7) g) $ \r ->
        fmap (\m -> (membroNome m, membroEstado m)) (procurarMembro 10 (membros r)) == Just ("Inês", Ativo))
  , ("adicionarMembro ao ginásio vazio dá id 1",
      seCorrer (adicionarMembro "A" Basico (Data 2026 1 1) vazio) ((== [1]) . idsDe . membros))
  , ("adicionarMembro nome vazio -> erro",
      adicionarMembro "" Basico (Data 2026 1 1) g == Left (NomeInvalido ""))
  , ("adicionarMembro data inválida -> erro",
      adicionarMembro "Rui" Basico (Data 2026 2 30) g == Left (DataInvalida (Data 2026 2 30)))
  , ("adicionarAula válida fica com id 8",
      seCorrer (adicionarAula Spinning 1 Quarta 19 12 g) (any ((== 8) . aulaId) . aulas))
  , ("adicionarAula: mesma hora noutro dia é permitida",
      seCorrer (adicionarAula Spinning 1 Terca 18 10 g) (const True))
  , ("adicionarAula instrutor inexistente -> erro",
      adicionarAula Yoga 9 Domingo 10 10 g == Left (InstrutorInexistente 9))
  , ("adicionarAula sem especialidade -> erro",
      adicionarAula Pilates 1 Sabado 11 10 g == Left (InstrutorSemEspecialidade 1 Pilates))
  , ("adicionarAula conflito de horário -> erro",
      adicionarAula Spinning 1 Segunda 18 10 g == Left (ConflitoHorario 1 Segunda 18))
  , ("adicionarAula hora 24 -> erro", adicionarAula Spinning 1 Quarta 24 10 g == Left (HoraInvalida 24))
  , ("adicionarAula capacidade 0 -> erro", adicionarAula Spinning 1 Quarta 19 0 g == Left (CapacidadeInvalida 0))
  ]

testesInscricoes :: [Teste]
testesInscricoes =
  [ ("inscrição válida é aceite", seCorrer (inscrever 7 2 g) ((== 3) . lugaresOcupados 2 . inscricoes))
  , ("inscrição válida regista o par certo", seCorrer (inscrever 7 2 g) (estaInscrito 7 2 . inscricoes))
  , ("aula cheia -> AulaCheia", inscrever 5 1 g == Left (AulaCheia 1))
  , ("aula de capacidade 1 cheia -> AulaCheia", inscrever 3 7 g == Left (AulaCheia 7))
  , ("plano sem acesso -> PlanoSemAcesso", inscrever 3 1 g == Left (PlanoSemAcesso Basico Spinning))
  , ("Standard em CrossTraining -> PlanoSemAcesso", inscrever 2 3 g == Left (PlanoSemAcesso Standard CrossTraining))
  , ("membro suspenso -> MembroNaoAtivo", inscrever 4 2 g == Left (MembroNaoAtivo 4 Suspenso))
  , ("membro cancelado -> MembroNaoAtivo", inscrever 6 5 g == Left (MembroNaoAtivo 6 Cancelado))
  , ("aula inexistente -> AulaInexistente", inscrever 1 99 g == Left (AulaInexistente 99))
  , ("membro inexistente -> MembroInexistente", inscrever 99 2 g == Left (MembroInexistente 99))
  , ("inscrição repetida -> JaInscrito", inscrever 1 2 g == Left (JaInscrito 1 2))
  , ("cancelarInscricao tira a inscrição", seCorrer (cancelarInscricao 1 1 g) (not . estaInscrito 1 1 . inscricoes))
  , ("depois de cancelar, a aula 1 volta a ter vaga",
      seCorrer (cancelarInscricao 1 1 g) $ \r -> maybe False (`temVaga` inscricoes r) (procurarAula 1 (aulas r)))
  , ("cancelar inscrição inexistente -> NaoInscrito", cancelarInscricao 3 1 g == Left (NaoInscrito 3 1))
  , ("cancelar em aula inexistente -> AulaInexistente", cancelarInscricao 1 99 g == Left (AulaInexistente 99))
  ]

testesEstadoPlano :: [Teste]
testesEstadoPlano =
  [ ("suspender a Ana tira-lhe as aulas", seCorrer (alterarEstado 1 Suspenso g) (null . aulasDoMembro 1))
  , ("suspender a Ana liberta lugar no Spinning",
      seCorrer (alterarEstado 1 Suspenso g) ((== 1) . lugaresOcupados 1 . inscricoes))
  , ("suspender não mexe nas inscrições dos outros",
      seCorrer (alterarEstado 1 Suspenso g) ((== [2, 3]) . map aulaId . aulasDoMembro 5))
  , ("reativar o Daniel funciona",
      seCorrer (alterarEstado 4 Ativo g) ((== Just Ativo) . fmap membroEstado . procurarMembro 4 . membros))
  , ("mesmo estado -> EstadoInalterado", alterarEstado 1 Ativo g == Left (EstadoInalterado 1 Ativo))
  , ("alterarEstado de membro inexistente -> erro", alterarEstado 99 Cancelado g == Left (MembroInexistente 99))
  , ("Eva passa a Standard e perde o CrossTraining (mantém Yoga)",
      seCorrer (mudarPlano 5 Standard g) ((== [2]) . map aulaId . aulasDoMembro 5))
  , ("Ana passa a Básico e perde Spinning e Yoga",
      seCorrer (mudarPlano 1 Basico g) (null . aulasDoMembro 1))
  , ("Carla passa a Premium e mantém a Musculação",
      seCorrer (mudarPlano 3 Premium g) ((== [5]) . map aulaId . aulasDoMembro 3))
  , ("mesmo plano -> PlanoInalterado", mudarPlano 1 Premium g == Left (PlanoInalterado 1 Premium))
  ]

testesPagamentos :: [Teste]
testesPagamentos =
  [ ("registarPagamento usa o preço do plano",
      seCorrer (registarPagamento 7 10 2026 g)
        (any (\p -> pagMembro p == 7 && pagMes p == 10 && pagValor p == 3000) . pagamentos))
  , ("Álvaro (entrou a 31/10) pode pagar outubro", seCorrer (registarPagamento 9 10 2026 g) (const True))
  , ("pagamento duplicado -> erro", registarPagamento 1 10 2026 g == Left (PagamentoDuplicado 1 10 2026))
  , ("Hugo não pode pagar outubro -> erro", registarPagamento 8 10 2026 g == Left (PagamentoAntesDaInscricao 8 10 2026))
  , ("mês 0 -> erro", registarPagamento 1 0 2026 g == Left (MesInvalido 0))
  , ("membro inexistente -> erro", registarPagamento 99 11 2026 g == Left (MembroInexistente 99))
  , ("temPagamento 1 10 2026", temPagamento 1 10 2026 (pagamentos g))
  , ("não temPagamento 7 10 2026", not (temPagamento 7 10 2026 (pagamentos g)))
  ]

testesLote :: [Teste]
testesLote =
  [ ("aplicar (Inscrever 7 2) = inscrever 7 2", aplicar (Inscrever 7 2) g == inscrever 7 2 g)
  , ("aplicarTodas [] não altera", aplicarTodas [] g == Right g)
  , ("aplicarTodas encadeia operações (novo membro e inscrição)",
      seCorrer (aplicarTodas [NovoMembro "Inês" Standard (Data 2026 11 7), Inscrever 10 2] g)
               (estaInscrito 10 2 . inscricoes))
  , ("aplicarTodas é transação: um erro anula tudo",
      aplicarTodas [Inscrever 7 2, Inscrever 5 1] g == Left (AulaCheia 1))
  , ("aplicarTodas devolve o primeiro erro do lote de exemplo",
      aplicarTodas operacoesExemplo g == Left (NomeInvalido "   "))
  , ("aplicarLote: 8 aceites e 15 recusadas",
      let rs = snd (aplicarLote operacoesExemplo g)
      in contarSe (either (const False) (const True) . snd) rs == 8 && length rs == 23)
  , ("aplicarLote: inscrições finais corretas",
      map (\i -> (inscMembro i, inscAula i)) (inscricoes gLote) == [(5, 2), (3, 5), (8, 7), (10, 2), (5, 1)])
  , ("aplicarLote: há 10 membros e 8 aulas", length (membros gLote) == 10 && length (aulas gLote) == 8)
  , ("depois do lote os dados continuam consistentes", null (validarGinasio gLote))
  , ("depois do lote nenhuma aula excede a capacidade",
      all (\a -> lugaresOcupados (aulaId a) (inscricoes gLote) <= aulaCapacidade a) (aulas gLote))
  , ("aplicarLote de lista vazia não altera", aplicarLote [] g == (g, []))
  ]

-- ---------------------------------------------------------------------------
-- Estatisticas
-- ---------------------------------------------------------------------------

testesEstatisticas :: [Teste]
testesEstatisticas =
  [ ("totalPagamentos = 35500", totalPagamentos (pagamentos g) == 35500)
  , ("totalPagamentos [] = 0", totalPagamentos [] == 0)
  , ("receitaDoMes 10 2026 = 14000", receitaDoMes 10 2026 (pagamentos g) == 14000)
  , ("receitaDoMes 9 2026 = 7500", receitaDoMes 9 2026 (pagamentos g) == 7500)
  , ("receitaDoMes sem pagamentos = 0", receitaDoMes 1 2020 (pagamentos g) == 0)
  , ("em dívida em out/2026 = Gabriela e Álvaro", idsDe (membrosEmDivida 10 2026 g) == [7, 9])
  , ("Hugo (inscrito em nov) não deve outubro", 8 `notElem` idsDe (membrosEmDivida 10 2026 g))
  , ("em dívida em nov/2026 = Carla, Gabriela e Álvaro", idsDe (membrosEmDivida 11 2026 g) == [3, 7, 9])
  , ("suspensos e cancelados não estão em dívida",
      all (`notElem` idsDe (membrosEmDivida 10 2026 g)) [4, 6])
  , ("valorEmDivida out/2026 = 7500", valorEmDivida 10 2026 g == 7500)
  , ("receitaPrevista out/2026 = 21500 (não conta o Hugo)", receitaPrevista 10 2026 g == 21500)
  , ("receitaPrevista nov/2026 = 23500", receitaPrevista 11 2026 g == 23500)
  , ("recebida + em dívida = prevista (vários meses, antes e depois do lote)",
      and [ receitaDoMes m 2026 (pagamentos x) + valorEmDivida m 2026 x == receitaPrevista m 2026 x
          | x <- [g, gLote], m <- [9 .. 12] ])
  , ("taxaCobranca out/2026 = 14000/21500",
      maybe False (aproximado (14000 / 21500)) (taxaCobranca 10 2026 g))
  , ("taxaCobranca sem receita prevista -> Nothing", taxaCobranca 10 2026 vazio == Nothing)
  , ("historicoPagamentos da Ana: set, out, nov", map pagMes (historicoPagamentos 1 (pagamentos g)) == [9, 10, 11])
  , ("historicoPagamentos de quem nunca pagou = []", null (historicoPagamentos 9 (pagamentos g)))
  , ("contagemPorPlano", contagemPorPlano (membros g) == [(Basico, 2), (Standard, 2), (Premium, 3)])
  , ("contagemPorPlano [] tem todos os planos a 0", map snd (contagemPorPlano []) == [0, 0, 0])
  , ("contagemPorEstado", contagemPorEstado (membros g) == [(Ativo, 7), (Suspenso, 1), (Cancelado, 1)])
  , ("membrosSemAulas = Gabriela e Álvaro", idsDe (membrosSemAulas g) == [7, 9])
  , ("taxaOcupacao da aula 1 = 100%", (taxaOcupacao (inscricoes g) =<< procurarAula 1 (aulas g)) == Just 1)
  , ("taxaOcupacao com capacidade 0 -> Nothing", taxaOcupacao [] (Aula 1 Yoga 1 Segunda 9 0) == Nothing)
  , ("rankingOcupacao: aulas cheias (1 e 7) primeiro", map (aulaId . fst) (take 2 (rankingOcupacao g)) == [1, 7])
  , ("rankingOcupacao: vazias no fim", map (aulaId . fst) (drop 5 (rankingOcupacao g)) == [4, 6])
  , ("popularidadeModalidades: empate mantém a ordem do tipo",
      map fst (take 3 (popularidadeModalidades g)) == [Musculacao, Spinning, Yoga])
  , ("cargaInstrutores: Ricardo e Sofia com 3, Marta com 1",
      map (\(i, n) -> (instrutorId i, n)) (cargaInstrutores g) == [(2, 3), (3, 3), (1, 1)])
  ]

-- ---------------------------------------------------------------------------
-- Format e Relatorio
-- ---------------------------------------------------------------------------

testesFormat :: [Teste]
testesFormat =
  [ ("formatarEuros 4500", formatarEuros 4500 == "45,00 €")
  , ("formatarEuros 5 (zero à esquerda nos cêntimos)", formatarEuros 5 == "0,05 €")
  , ("formatarEuros 0", formatarEuros 0 == "0,00 €")
  , ("formatarEuros negativo", formatarEuros (-150) == "-1,50 €")
  , ("formatarPercentagem 0.6512", formatarPercentagem 0.6512 == "65,1 %")
  , ("formatarPercentagem 0 e 1", formatarPercentagem 0 == "0,0 %" && formatarPercentagem 1 == "100,0 %")
  , ("quantidade singular/plural",
      quantidade 1 "aula" "aulas" == "1 aula" && quantidade 0 "aula" "aulas" == "0 aulas")
  , ("descreverData com zeros", descreverData (Data 2026 11 3) == "03/11/2026")
  , ("descreverMes 3 2026", descreverMes 3 2026 == "março de 2026")
  , ("descreverMes inválido não rebenta", descreverMes 13 2026 == "mês 13 de 2026")
  , ("descreverPlano com acento", descreverPlano Basico == "Básico")
  , ("descreverDia com acento", descreverDia Terca == "Terça" && descreverDia Sabado == "Sábado")
  , ("descreverModalidade com acento", descreverModalidade Musculacao == "Musculação")
  , ("descreverMembro",
      fmap descreverMembro (procurarMembro 3 (membros g)) == Just "#3 Carla Mendes | Básico | Ativo | desde 10/03/2025")
  , ("descreverAula mostra instrutor e lotação",
      fmap (descreverAula g) (procurarAula 1 (aulas g))
        == Just "#1 Spinning | Segunda às 18:00 | Marta Sousa | 2/2 inscritos")
  , ("descreverAula com instrutor desconhecido",
      descreverAula vazio (Aula 1 Yoga 9 Segunda 9 5) == "#1 Yoga | Segunda às 09:00 | instrutor desconhecido | 0/5 inscritos")
  , ("descreverErro AulaCheia", descreverErro (AulaCheia 1) == "a aula #1 está cheia")
  , ("descreverErro PlanoSemAcesso",
      descreverErro (PlanoSemAcesso Basico Spinning) == "o plano Básico não dá acesso a Spinning")
  , ("descreverOperacao Inscrever", descreverOperacao (Inscrever 7 2) == "Inscrever membro #7 na aula #2")
  ]

testesRelatorio :: [Teste]
testesRelatorio =
  [ ("relatorioValidacao de dados consistentes",
      relatorioValidacao "X" g == ["X: dados consistentes"])
  , ("relatorioValidacao lista um erro por linha",
      length (relatorioValidacao "X" ginasioInconsistente) == 12)
  , ("relatorioMembros tem uma linha por membro", length (relatorioMembros g) == 9)
  , ("relatorioLote termina com o resumo",
      lastMaybe (fst (relatorioLote g operacoesExemplo)) == Just "8 de 23 operações aceites")
  , ("relatorioPagamentos sem devedores diz (nenhum)",
      lastMaybe (relatorioPagamentos 10 2026 vazio) == Just "  (nenhum)")
  ]
  where
    lastMaybe [] = Nothing
    lastMaybe xs = Just (last xs)
