-- | Regras de negócio do ginásio.
--
-- Todas as funções deste módulo são /puras/ (sem IO).
--
-- Fase 2:
--
-- * as consultas sobre listas usam 'map', 'filter', 'any', folds e
--   composição em vez de recursão explícita;
-- * as pesquisas devolvem 'Maybe' (pode não existir) e as operações devolvem
--   @Either Erro Ginasio@ (podem ser recusadas, e dizem porquê);
-- * as operações encadeiam-se em blocos @do@ sobre 'Either': o primeiro
--   'Left' interrompe a operação.
module Domain
  ( -- * Planos
    precoMensal
  , planoPermite
    -- * Pesquisa
  , procurarMembro
  , procurarAula
  , procurarInstrutor
  , obterMembro
  , obterAula
  , obterInstrutor
  , proximoId
    -- * Consultas sobre membros
  , membrosAtivos
  , membrosComEstado
  , membrosDoPlano
  , ordenarPorNome
  , jaEraMembro
    -- * Consultas sobre aulas e inscrições
  , aulasDoDia
  , aulasDaModalidade
  , aulasDoInstrutor
  , aulasDoMembro
  , inscritosNaAula
  , horarioSemanal
  , lugaresOcupados
  , lugaresLivres
  , temVaga
  , estaInscrito
  , instrutorOcupado
    -- * Consultas sobre pagamentos
  , temPagamento
    -- * Operações (podem falhar)
  , adicionarMembro
  , adicionarAula
  , alterarEstado
  , mudarPlano
  , inscrever
  , cancelarInscricao
  , registarPagamento
    -- * Aplicação de operações
  , aplicar
  , aplicarTodas
  , aplicarLote
  ) where

import Data.List (find)
import Data.Maybe (mapMaybe)

import Model
import Util
import Validation

-- ---------------------------------------------------------------------------
-- Planos
-- ---------------------------------------------------------------------------

-- | Mensalidade de cada plano, em cêntimos.
precoMensal :: Plano -> Centimos
precoMensal Basico   = 2000
precoMensal Standard = 3000
precoMensal Premium  = 4500

-- | Indica se um plano dá acesso a uma modalidade.
--
-- * Básico: apenas musculação;
-- * Standard: tudo exceto crosstraining;
-- * Premium: tudo.
planoPermite :: Plano -> Modalidade -> Bool
planoPermite Premium  _             = True
planoPermite Standard CrossTraining = False
planoPermite Standard _             = True
planoPermite Basico   Musculacao    = True
planoPermite Basico   _             = False

-- ---------------------------------------------------------------------------
-- Pesquisa
-- ---------------------------------------------------------------------------

-- | Pesquisa genérica por identificador: recebe a função que extrai o id.
procurarPorId :: (a -> Id) -> Id -> [a] -> Maybe a
procurarPorId campo i = find ((== i) . campo)

procurarMembro :: Id -> [Membro] -> Maybe Membro
procurarMembro = procurarPorId membroId

procurarAula :: Id -> [Aula] -> Maybe Aula
procurarAula = procurarPorId aulaId

procurarInstrutor :: Id -> [Instrutor] -> Maybe Instrutor
procurarInstrutor = procurarPorId instrutorId

-- | Como 'procurarMembro', mas com o erro já preparado para uso em 'Either'.
obterMembro :: Id -> Ginasio -> Either Erro Membro
obterMembro i = maybeParaEither (MembroInexistente i) . procurarMembro i . membros

obterAula :: Id -> Ginasio -> Either Erro Aula
obterAula i = maybeParaEither (AulaInexistente i) . procurarAula i . aulas

obterInstrutor :: Id -> Ginasio -> Either Erro Instrutor
obterInstrutor i = maybeParaEither (InstrutorInexistente i) . procurarInstrutor i . instrutores

-- | Próximo identificador livre (maior id + 1; 1 se a lista for vazia).
proximoId :: (a -> Id) -> [a] -> Id
proximoId campo = (+ 1) . foldr (max . campo) 0

-- ---------------------------------------------------------------------------
-- Consultas sobre membros
-- ---------------------------------------------------------------------------

membrosComEstado :: Estado -> [Membro] -> [Membro]
membrosComEstado e = filter ((== e) . membroEstado)

membrosAtivos :: [Membro] -> [Membro]
membrosAtivos = membrosComEstado Ativo

-- | Membros ativos de um dado plano.
membrosDoPlano :: Plano -> [Membro] -> [Membro]
membrosDoPlano p = filter ((== p) . membroPlano) . membrosAtivos

-- | Ordenação alfabética que ignora maiúsculas e acentos.
ordenarPorNome :: [Membro] -> [Membro]
ordenarPorNome = ordenarPorChave (normalizarTexto . membroNome)

-- | O membro já estava inscrito no ginásio no mês/ano indicado?
-- (Pares comparam-se lexicograficamente: primeiro o ano, depois o mês.)
jaEraMembro :: Int -> Int -> Membro -> Bool
jaEraMembro mes ano m = (dataAno (membroDesde m), dataMes (membroDesde m)) <= (ano, mes)

-- ---------------------------------------------------------------------------
-- Consultas sobre aulas e inscrições
-- ---------------------------------------------------------------------------

-- | Aulas de um dia, por ordem de hora.
aulasDoDia :: DiaSemana -> [Aula] -> [Aula]
aulasDoDia d = ordenarPorChave aulaHora . filter ((== d) . aulaDia)

aulasDaModalidade :: Modalidade -> [Aula] -> [Aula]
aulasDaModalidade m = filter ((== m) . aulaModalidade)

aulasDoInstrutor :: Id -> [Aula] -> [Aula]
aulasDoInstrutor i = filter ((== i) . aulaInstrutor)

-- | Aulas em que um membro está inscrito.
aulasDoMembro :: Id -> Ginasio -> [Aula]
aulasDoMembro m g =
  mapMaybe ((`procurarAula` aulas g) . inscAula)
    . filter ((== m) . inscMembro)
    $ inscricoes g

-- | Membros inscritos numa aula.
inscritosNaAula :: Id -> Ginasio -> [Membro]
inscritosNaAula a g =
  mapMaybe ((`procurarMembro` membros g) . inscMembro)
    . filter ((== a) . inscAula)
    $ inscricoes g

-- | Horário da semana: só os dias que têm aulas, cada um ordenado por hora.
horarioSemanal :: [Aula] -> [(DiaSemana, [Aula])]
horarioSemanal as =
  filter (not . null . snd) (map (\d -> (d, aulasDoDia d as)) [minBound .. maxBound])

-- | Número de inscritos numa aula.
lugaresOcupados :: Id -> [Inscricao] -> Int
lugaresOcupados a = contarSe ((== a) . inscAula)

lugaresLivres :: Aula -> [Inscricao] -> Int
lugaresLivres a is = aulaCapacidade a - lugaresOcupados (aulaId a) is

temVaga :: Aula -> [Inscricao] -> Bool
temVaga a = (> 0) . lugaresLivres a

estaInscrito :: Id -> Id -> [Inscricao] -> Bool
estaInscrito m a = any (\i -> inscMembro i == m && inscAula i == a)

-- | O instrutor já tem uma aula nesse dia e hora?
instrutorOcupado :: Id -> DiaSemana -> Int -> [Aula] -> Bool
instrutorOcupado i d h = any (\a -> aulaDia a == d && aulaHora a == h) . aulasDoInstrutor i

-- ---------------------------------------------------------------------------
-- Consultas sobre pagamentos
-- ---------------------------------------------------------------------------

-- | O membro já pagou a mensalidade desse mês/ano?
temPagamento :: Id -> Int -> Int -> [Pagamento] -> Bool
temPagamento m mes ano = any (\p -> pagMembro p == m && pagMes p == mes && pagAno p == ano)

-- ---------------------------------------------------------------------------
-- Operações
-- ---------------------------------------------------------------------------

-- | Regista um novo membro (ativo) com o próximo identificador livre.
adicionarMembro :: String -> Plano -> Data -> Ginasio -> Either Erro Ginasio
adicionarMembro nome plano desde g = do
  nomeOk  <- validarNome nome
  dataOk  <- validarData desde
  let novo = Membro (proximoId membroId (membros g)) nomeOk plano Ativo dataOk
  return g { membros = membros g ++ [novo] }

-- | Cria uma aula. O instrutor tem de existir, ter essa especialidade e não
-- ter outra aula no mesmo dia e hora.
adicionarAula :: Modalidade -> Id -> DiaSemana -> Int -> Int -> Ginasio -> Either Erro Ginasio
adicionarAula modal idI dia hora capacidade g = do
  instrutor <- obterInstrutor idI g
  horaOk    <- validarHora hora
  capOk     <- validarCapacidade capacidade
  exigir (modal `elem` instrutorEspecialidades instrutor) (InstrutorSemEspecialidade idI modal)
  exigir (not (instrutorOcupado idI dia horaOk (aulas g))) (ConflitoHorario idI dia horaOk)
  let nova = Aula (proximoId aulaId (aulas g)) modal idI dia horaOk capOk
  return g { aulas = aulas g ++ [nova] }

-- | Altera o estado de um membro. Se deixar de estar ativo, perde as
-- inscrições nas aulas (os lugares ficam livres para outros).
alterarEstado :: Id -> Estado -> Ginasio -> Either Erro Ginasio
alterarEstado idM e g = do
  m <- obterMembro idM g
  exigir (membroEstado m /= e) (EstadoInalterado idM e)
  let inscricoes'
        | e == Ativo = inscricoes g
        | otherwise  = filter ((/= idM) . inscMembro) (inscricoes g)
  return g { membros    = atualizarSe ((== idM) . membroId) (\x -> x { membroEstado = e }) (membros g)
           , inscricoes = inscricoes' }

-- | Muda o plano de um membro. As inscrições em aulas a que o novo plano não
-- dá acesso são removidas.
mudarPlano :: Id -> Plano -> Ginasio -> Either Erro Ginasio
mudarPlano idM p g = do
  m <- obterMembro idM g
  exigir (membroPlano m /= p) (PlanoInalterado idM p)
  let continuaPermitida i =
        inscMembro i /= idM
          || maybe False (planoPermite p . aulaModalidade) (procurarAula (inscAula i) (aulas g))
  return g { membros    = atualizarSe ((== idM) . membroId) (\x -> x { membroPlano = p }) (membros g)
           , inscricoes = filter continuaPermitida (inscricoes g) }

-- | Inscreve um membro numa aula. Em caso de recusa, o 'Left' diz o motivo.
inscrever :: Id -> Id -> Ginasio -> Either Erro Ginasio
inscrever idM idA g = do
  m <- obterMembro idM g
  a <- obterAula idA g
  exigir (membroEstado m == Ativo) (MembroNaoAtivo idM (membroEstado m))
  exigir (planoPermite (membroPlano m) (aulaModalidade a))
         (PlanoSemAcesso (membroPlano m) (aulaModalidade a))
  exigir (not (estaInscrito idM idA (inscricoes g))) (JaInscrito idM idA)
  exigir (temVaga a (inscricoes g)) (AulaCheia idA)
  return g { inscricoes = inscricoes g ++ [Inscricao idM idA] }

-- | Remove a inscrição de um membro numa aula.
cancelarInscricao :: Id -> Id -> Ginasio -> Either Erro Ginasio
cancelarInscricao idM idA g = do
  _ <- obterMembro idM g
  _ <- obterAula idA g
  exigir (estaInscrito idM idA (inscricoes g)) (NaoInscrito idM idA)
  let mesma i = inscMembro i == idM && inscAula i == idA
  return g { inscricoes = filter (not . mesma) (inscricoes g) }

-- | Regista o pagamento da mensalidade de um mês. O valor é calculado a
-- partir do plano (não é possível pagar "a menos"). Não se aceitam
-- pagamentos repetidos nem de meses anteriores à inscrição.
registarPagamento :: Id -> Int -> Int -> Ginasio -> Either Erro Ginasio
registarPagamento idM mes ano g = do
  m     <- obterMembro idM g
  mesOk <- validarMes mes
  exigir (jaEraMembro mesOk ano m) (PagamentoAntesDaInscricao idM mesOk ano)
  exigir (not (temPagamento idM mesOk ano (pagamentos g))) (PagamentoDuplicado idM mesOk ano)
  let novo = Pagamento idM mesOk ano (precoMensal (membroPlano m))
  return g { pagamentos = pagamentos g ++ [novo] }

-- ---------------------------------------------------------------------------
-- Aplicação de operações
-- ---------------------------------------------------------------------------

-- | Traduz uma 'Operacao' (dados) na função que a executa.
aplicar :: Operacao -> Ginasio -> Either Erro Ginasio
aplicar (NovoMembro nome plano desde)     = adicionarMembro nome plano desde
aplicar (NovaAula modal idI dia hora cap) = adicionarAula modal idI dia hora cap
aplicar (AlterarEstado idM e)             = alterarEstado idM e
aplicar (MudarPlano idM p)                = mudarPlano idM p
aplicar (Inscrever idM idA)               = inscrever idM idA
aplicar (CancelarInscricao idM idA)       = cancelarInscricao idM idA
aplicar (RegistarPagamento idM mes ano)   = registarPagamento idM mes ano

-- | Aplica todas as operações por ordem, como uma transação: se alguma
-- falhar, o resultado é esse erro e nenhuma alteração é mantida.
--
-- É um fold com '>>=': @Right g >>= op1 >>= op2 >>= ...@
aplicarTodas :: [Operacao] -> Ginasio -> Either Erro Ginasio
aplicarTodas ops g = foldl (>>=) (Right g) (map aplicar ops)

-- | Aplica as operações por ordem, ignorando as que falham. Devolve o
-- ginásio final e o resultado de cada operação (para relatório).
aplicarLote :: [Operacao] -> Ginasio -> (Ginasio, [(Operacao, Either Erro ())])
aplicarLote ops g0 = (gFinal, reverse resultados)
  where
    (gFinal, resultados) = foldl passo (g0, []) ops

    passo (g, rs) op = case aplicar op g of
      Left e   -> (g,  (op, Left e)   : rs)
      Right g' -> (g', (op, Right ()) : rs)
