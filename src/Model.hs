-- | Modelo de domínio do Sistema de Gestão de Ginásio.
--
-- Este módulo contém apenas tipos de dados (sem lógica): é a "linguagem"
-- comum a todos os outros módulos.
--
-- Novidades da Fase 2:
--
-- * 'Erro' — tipo algébrico com todos os motivos pelos quais uma operação
--   pode falhar (usado com 'Either');
-- * 'Operacao' — as operações sobre o ginásio passam a ser /dados/, o que
--   permite guardá-las numa lista, aplicá-las com um fold e, na Fase 3,
--   lê-las de um ficheiro ou de um menu.
module Model
  ( -- * Tipos auxiliares
    Id
  , Centimos
  , Data (..)
  , DiaSemana (..)
    -- * Enumerações do domínio
  , Plano (..)
  , Estado (..)
  , Modalidade (..)
    -- * Entidades
  , Membro (..)
  , Instrutor (..)
  , Aula (..)
  , Inscricao (..)
  , Pagamento (..)
    -- * Estado global do ginásio
  , Ginasio (..)
    -- * Operações e erros
  , Operacao (..)
  , Erro (..)
  ) where

-- | Identificador único de uma entidade.
type Id = Int

-- | Valores monetários guardados em cêntimos (evita erros de vírgula flutuante).
type Centimos = Int

-- | Data de calendário simples. A ordem dos campos (ano, mês, dia) faz com
-- que o 'Ord' derivado compare datas corretamente.
data Data = Data
  { dataAno :: Int
  , dataMes :: Int
  , dataDia :: Int
  } deriving (Show, Eq, Ord)

data DiaSemana
  = Segunda | Terca | Quarta | Quinta | Sexta | Sabado | Domingo
  deriving (Show, Eq, Ord, Enum, Bounded)

-- | Plano de subscrição de um membro.
data Plano = Basico | Standard | Premium
  deriving (Show, Eq, Ord, Enum, Bounded)

-- | Estado da subscrição de um membro.
data Estado = Ativo | Suspenso | Cancelado
  deriving (Show, Eq, Ord, Enum, Bounded)

data Modalidade
  = Musculacao | Spinning | Yoga | Pilates | CrossTraining | Zumba
  deriving (Show, Eq, Ord, Enum, Bounded)

data Membro = Membro
  { membroId     :: Id
  , membroNome   :: String
  , membroPlano  :: Plano
  , membroEstado :: Estado
  , membroDesde  :: Data      -- ^ data de inscrição no ginásio
  } deriving (Show, Eq)

data Instrutor = Instrutor
  { instrutorId             :: Id
  , instrutorNome           :: String
  , instrutorEspecialidades :: [Modalidade]
  } deriving (Show, Eq)

data Aula = Aula
  { aulaId         :: Id
  , aulaModalidade :: Modalidade
  , aulaInstrutor  :: Id        -- ^ referência a 'instrutorId'
  , aulaDia        :: DiaSemana
  , aulaHora       :: Int       -- ^ hora de início (0-23); cada aula dura 1 hora
  , aulaCapacidade :: Int       -- ^ número máximo de inscritos (>= 1)
  } deriving (Show, Eq)

-- | Ligação entre um membro e uma aula (relação N-para-N).
data Inscricao = Inscricao
  { inscMembro :: Id            -- ^ referência a 'membroId'
  , inscAula   :: Id            -- ^ referência a 'aulaId'
  } deriving (Show, Eq)

data Pagamento = Pagamento
  { pagMembro :: Id             -- ^ referência a 'membroId'
  , pagMes    :: Int            -- ^ mês a que a mensalidade diz respeito (1-12)
  , pagAno    :: Int
  , pagValor  :: Centimos
  } deriving (Show, Eq)

-- | Todo o estado do ginásio num único valor imutável.
data Ginasio = Ginasio
  { membros     :: [Membro]
  , instrutores :: [Instrutor]
  , aulas       :: [Aula]
  , inscricoes  :: [Inscricao]
  , pagamentos  :: [Pagamento]
  } deriving (Show, Eq)

-- | Operações que alteram o estado do ginásio, representadas como dados.
data Operacao
  = NovoMembro String Plano Data                  -- ^ nome, plano, data de inscrição
  | NovaAula Modalidade Id DiaSemana Int Int      -- ^ modalidade, instrutor, dia, hora, capacidade
  | AlterarEstado Id Estado                       -- ^ membro, novo estado
  | MudarPlano Id Plano                           -- ^ membro, novo plano
  | Inscrever Id Id                               -- ^ membro, aula
  | CancelarInscricao Id Id                       -- ^ membro, aula
  | RegistarPagamento Id Int Int                  -- ^ membro, mês, ano
  deriving (Show, Eq)

-- | Todos os motivos pelos quais uma operação pode ser recusada ou pelos
-- quais os dados podem estar inconsistentes.
data Erro
  = MembroInexistente Id
  | AulaInexistente Id
  | InstrutorInexistente Id
  | IdRepetido String Id                    -- ^ tipo de entidade, id
  | MembroNaoAtivo Id Estado
  | PlanoSemAcesso Plano Modalidade
  | JaInscrito Id Id                        -- ^ membro, aula
  | NaoInscrito Id Id                       -- ^ membro, aula
  | AulaCheia Id
  | InstrutorSemEspecialidade Id Modalidade
  | ConflitoHorario Id DiaSemana Int        -- ^ instrutor já tem aula a essa hora
  | EstadoInalterado Id Estado
  | PlanoInalterado Id Plano
  | PagamentoDuplicado Id Int Int           -- ^ membro, mês, ano
  | PagamentoAntesDaInscricao Id Int Int    -- ^ membro, mês, ano
  | MesInvalido Int
  | DataInvalida Data
  | HoraInvalida Int
  | CapacidadeInvalida Int
  | NomeInvalido String
  deriving (Show, Eq)
