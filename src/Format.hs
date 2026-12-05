-- | Funções de apresentação (texto legível). Mantidas fora do 'Domain'
-- para separar regras de negócio de formatação.
module Format
  ( -- * Valores
    formatarEuros
  , formatarPercentagem
  , quantidade
  , descreverData
  , descreverMes
    -- * Enumerações (em português, com acentos)
  , descreverPlano
  , descreverEstado
  , descreverModalidade
  , descreverDia
    -- * Entidades
  , descreverMembro
  , descreverAula
    -- * Operações e erros
  , descreverOperacao
  , descreverErro
  ) where

import Data.Maybe (fromMaybe)

import Domain (lugaresOcupados, procurarInstrutor)
import Model

-- | @formatarEuros 4500 == "45,00 €"@
formatarEuros :: Centimos -> String
formatarEuros c
  | c < 0     = '-' : formatarEuros (negate c)
  | otherwise = show (c `div` 100) ++ "," ++ pad2 (c `mod` 100) ++ " €"

-- | Fração entre 0 e 1 como percentagem com uma casa decimal:
-- @formatarPercentagem 0.6512 == "65,1 %"@
formatarPercentagem :: Double -> String
formatarPercentagem x = show (d `div` 10) ++ "," ++ show (d `mod` 10) ++ " %"
  where
    d = round (x * 1000) :: Int

-- | Número com a palavra no singular ou no plural:
-- @quantidade 1 "aula" "aulas" == "1 aula"@
quantidade :: Int -> String -> String -> String
quantidade 1 singular _ = "1 " ++ singular
quantidade n _ plural   = show n ++ " " ++ plural

-- | @descreverData (Data 2026 11 3) == "03/11/2026"@
descreverData :: Data -> String
descreverData (Data a m d) = pad2 d ++ "/" ++ pad2 m ++ "/" ++ show a

-- | @descreverMes 10 2026 == "outubro de 2026"@
descreverMes :: Int -> Int -> String
descreverMes mes ano = fromMaybe ("mês " ++ show mes) (lookup mes nomes) ++ " de " ++ show ano
  where
    nomes = zip [1 ..] [ "janeiro", "fevereiro", "março", "abril", "maio", "junho", "julho"
                       , "agosto", "setembro", "outubro", "novembro", "dezembro" ]

descreverPlano :: Plano -> String
descreverPlano Basico   = "Básico"
descreverPlano Standard = "Standard"
descreverPlano Premium  = "Premium"

descreverEstado :: Estado -> String
descreverEstado Ativo     = "Ativo"
descreverEstado Suspenso  = "Suspenso"
descreverEstado Cancelado = "Cancelado"

descreverModalidade :: Modalidade -> String
descreverModalidade Musculacao    = "Musculação"
descreverModalidade Spinning      = "Spinning"
descreverModalidade Yoga          = "Yoga"
descreverModalidade Pilates       = "Pilates"
descreverModalidade CrossTraining = "CrossTraining"
descreverModalidade Zumba         = "Zumba"

descreverDia :: DiaSemana -> String
descreverDia Segunda = "Segunda"
descreverDia Terca   = "Terça"
descreverDia Quarta  = "Quarta"
descreverDia Quinta  = "Quinta"
descreverDia Sexta   = "Sexta"
descreverDia Sabado  = "Sábado"
descreverDia Domingo = "Domingo"

descreverMembro :: Membro -> String
descreverMembro m =
  "#" ++ show (membroId m) ++ " " ++ membroNome m
    ++ " | " ++ descreverPlano (membroPlano m)
    ++ " | " ++ descreverEstado (membroEstado m)
    ++ " | desde " ++ descreverData (membroDesde m)

-- | Descrição de uma aula com o nome do instrutor e a lotação atual.
descreverAula :: Ginasio -> Aula -> String
descreverAula g a =
  "#" ++ show (aulaId a) ++ " " ++ descreverModalidade (aulaModalidade a)
    ++ " | " ++ descreverDia (aulaDia a) ++ " às " ++ pad2 (aulaHora a) ++ ":00"
    ++ " | " ++ nomeInstrutor
    ++ " | " ++ show (lugaresOcupados (aulaId a) (inscricoes g))
    ++ "/" ++ show (aulaCapacidade a) ++ " inscritos"
  where
    nomeInstrutor = maybe "instrutor desconhecido" instrutorNome
                          (procurarInstrutor (aulaInstrutor a) (instrutores g))

descreverOperacao :: Operacao -> String
descreverOperacao (NovoMembro nome plano d) =
  "Novo membro \"" ++ nome ++ "\" (" ++ descreverPlano plano ++ ", " ++ descreverData d ++ ")"
descreverOperacao (NovaAula m i d h c) =
  "Nova aula de " ++ descreverModalidade m ++ " (instrutor #" ++ show i ++ ", "
    ++ descreverDia d ++ " às " ++ pad2 h ++ ":00, " ++ show c ++ " lugares)"
descreverOperacao (AlterarEstado m e) =
  "Membro #" ++ show m ++ " passa a " ++ descreverEstado e
descreverOperacao (MudarPlano m p) =
  "Membro #" ++ show m ++ " muda para o plano " ++ descreverPlano p
descreverOperacao (Inscrever m a) =
  "Inscrever membro #" ++ show m ++ " na aula #" ++ show a
descreverOperacao (CancelarInscricao m a) =
  "Cancelar inscrição do membro #" ++ show m ++ " na aula #" ++ show a
descreverOperacao (RegistarPagamento m mes ano) =
  "Pagamento do membro #" ++ show m ++ " referente a " ++ descreverMes mes ano

-- | Mensagem de erro para o utilizador.
descreverErro :: Erro -> String
descreverErro (MembroInexistente i) = "o membro #" ++ show i ++ " não existe"
descreverErro (AulaInexistente i) = "a aula #" ++ show i ++ " não existe"
descreverErro (InstrutorInexistente i) = "o instrutor #" ++ show i ++ " não existe"
descreverErro (IdRepetido tipo i) = "há mais do que um " ++ tipo ++ " com o id #" ++ show i
descreverErro (MembroNaoAtivo i e) =
  "o membro #" ++ show i ++ " não está ativo (" ++ descreverEstado e ++ ")"
descreverErro (PlanoSemAcesso p m) =
  "o plano " ++ descreverPlano p ++ " não dá acesso a " ++ descreverModalidade m
descreverErro (JaInscrito m a) =
  "o membro #" ++ show m ++ " já está inscrito na aula #" ++ show a
descreverErro (NaoInscrito m a) =
  "o membro #" ++ show m ++ " não está inscrito na aula #" ++ show a
descreverErro (AulaCheia a) = "a aula #" ++ show a ++ " está cheia"
descreverErro (InstrutorSemEspecialidade i m) =
  "o instrutor #" ++ show i ++ " não dá aulas de " ++ descreverModalidade m
descreverErro (ConflitoHorario i d h) =
  "o instrutor #" ++ show i ++ " já tem aula " ++ descreverDia d ++ " às " ++ pad2 h ++ ":00"
descreverErro (EstadoInalterado i e) =
  "o membro #" ++ show i ++ " já está " ++ descreverEstado e
descreverErro (PlanoInalterado i p) =
  "o membro #" ++ show i ++ " já tem o plano " ++ descreverPlano p
descreverErro (PagamentoDuplicado i mes ano) =
  "o membro #" ++ show i ++ " já pagou " ++ descreverMes mes ano
descreverErro (PagamentoAntesDaInscricao i mes ano) =
  "o membro #" ++ show i ++ " ainda não era membro em " ++ descreverMes mes ano
descreverErro (MesInvalido m) = "mês inválido: " ++ show m
descreverErro (DataInvalida d) = "data inválida: " ++ descreverData d
descreverErro (HoraInvalida h) = "hora inválida: " ++ show h
descreverErro (CapacidadeInvalida c) = "capacidade inválida: " ++ show c
descreverErro (NomeInvalido n) = "nome inválido: \"" ++ n ++ "\""

pad2 :: Int -> String
pad2 n
  | n >= 0 && n < 10 = '0' : show n
  | otherwise        = show n
