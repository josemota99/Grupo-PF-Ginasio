-- | Dados de teste para demonstração e para os testes automáticos.
--
-- Cenário (hoje = novembro de 2026):
--
-- /Casos normais/
--
-- * 9 membros em estados e planos diferentes, 3 instrutores, 7 aulas;
-- * pagamentos de setembro, outubro e novembro.
--
-- /Casos limite/
--
-- * a aula 1 (Spinning) está cheia (capacidade 2, 2 inscritos);
-- * a aula 7 (Musculação ao sábado) tem capacidade 1 e já está cheia;
-- * as aulas 4 e 6 não têm inscritos; ao domingo não há aulas;
-- * o Álvaro (membro 9) inscreveu-se no último dia de outubro: deve outubro;
-- * o Hugo (membro 8) inscreveu-se em novembro: não deve outubro;
-- * o nome "Álvaro" testa a ordenação com acentos.
--
-- /Situações de erro/
--
-- * 'operacoesExemplo' mistura operações válidas e inválidas;
-- * 'ginasioInconsistente' tem dados corrompidos (ids repetidos, referências
--   para entidades que não existem, datas/horas/meses impossíveis).
module SampleData
  ( ginasioExemplo
  , membrosExemplo
  , instrutoresExemplo
  , aulasExemplo
  , inscricoesExemplo
  , pagamentosExemplo
  , tentativasExemplo
  , operacoesExemplo
  , ginasioInconsistente
  ) where

import Model

ginasioExemplo :: Ginasio
ginasioExemplo = Ginasio
  { membros     = membrosExemplo
  , instrutores = instrutoresExemplo
  , aulas       = aulasExemplo
  , inscricoes  = inscricoesExemplo
  , pagamentos  = pagamentosExemplo
  }

membrosExemplo :: [Membro]
membrosExemplo =
  [ Membro 1 "Ana Ribeiro"    Premium  Ativo     (Data 2024  9  2)
  , Membro 2 "Bruno Costa"    Standard Ativo     (Data 2025  1 15)
  , Membro 3 "Carla Mendes"   Basico   Ativo     (Data 2025  3 10)
  , Membro 4 "Daniel Pinto"   Standard Suspenso  (Data 2025  6  1)
  , Membro 5 "Eva Santos"     Premium  Ativo     (Data 2025  9 20)
  , Membro 6 "Filipe Araújo"  Basico   Cancelado (Data 2024 11  5)
  , Membro 7 "Gabriela Lopes" Standard Ativo     (Data 2026  2 12)
  , Membro 8 "Hugo Martins"   Basico   Ativo     (Data 2026 11  3)
  , Membro 9 "Álvaro Nunes"   Premium  Ativo     (Data 2026 10 31)
  ]

instrutoresExemplo :: [Instrutor]
instrutoresExemplo =
  [ Instrutor 1 "Marta Sousa"    [Spinning, CrossTraining]
  , Instrutor 2 "Ricardo Faria"  [Musculacao, CrossTraining]
  , Instrutor 3 "Sofia Teixeira" [Yoga, Pilates, Zumba]
  ]

aulasExemplo :: [Aula]
aulasExemplo =
  [ Aula 1 Spinning      1 Segunda 18  2
  , Aula 2 Yoga          3 Terca   19 10
  , Aula 3 CrossTraining 2 Quarta  18  3
  , Aula 4 Pilates       3 Quinta  10  8
  , Aula 5 Musculacao    2 Segunda  9 15
  , Aula 6 Zumba         3 Sexta   19 12
  , Aula 7 Musculacao    2 Sabado  10  1
  ]

inscricoesExemplo :: [Inscricao]
inscricoesExemplo =
  [ Inscricao 1 1
  , Inscricao 2 1   -- aula 1 fica cheia
  , Inscricao 1 2
  , Inscricao 5 2
  , Inscricao 5 3
  , Inscricao 3 5
  , Inscricao 8 7   -- aula 7 (capacidade 1) fica cheia
  ]

pagamentosExemplo :: [Pagamento]
pagamentosExemplo =
  [ Pagamento 1  9 2026 4500
  , Pagamento 7  9 2026 3000
  , Pagamento 1 10 2026 4500
  , Pagamento 2 10 2026 3000
  , Pagamento 3 10 2026 2000
  , Pagamento 5 10 2026 4500
  , Pagamento 1 11 2026 4500
  , Pagamento 2 11 2026 3000
  , Pagamento 5 11 2026 4500
  , Pagamento 8 11 2026 2000
  ]

-- | Tentativas independentes (cada uma sobre o 'ginasioExemplo' original),
-- uma por cada tipo de recusa de inscrição.
tentativasExemplo :: [(String, Operacao)]
tentativasExemplo =
  [ ("Gabriela (Standard) em Yoga",              Inscrever 7 2)
  , ("Eva em Spinning",                          Inscrever 5 1)
  , ("Carla (Básico) em Spinning",               Inscrever 3 1)
  , ("Daniel (suspenso) em Yoga",                Inscrever 4 2)
  , ("Ana outra vez em Yoga",                    Inscrever 1 2)
  , ("Ana numa aula que não existe",             Inscrever 1 99)
  , ("Membro que não existe em Yoga",            Inscrever 99 2)
  ]

-- | Lote de operações aplicado em sequência: cada uma vê o resultado das
-- anteriores. Mistura casos válidos e inválidos.
operacoesExemplo :: [Operacao]
operacoesExemplo =
  [ NovoMembro "Inês Carvalho" Standard (Data 2026 11 7)   -- ok, fica com o id 10
  , NovoMembro "   " Basico (Data 2026 11 7)                -- nome vazio
  , NovoMembro "Rui Sá" Premium (Data 2026 2 30)            -- 30 de fevereiro
  , Inscrever 10 2                                          -- ok (Inês em Yoga)
  , Inscrever 10 3                                          -- Standard sem CrossTraining
  , Inscrever 5 1                                           -- Spinning cheio
  , CancelarInscricao 2 1                                   -- ok, liberta um lugar
  , Inscrever 5 1                                           -- agora já há vaga
  , CancelarInscricao 2 1                                   -- já não está inscrito
  , AlterarEstado 1 Suspenso                                -- ok, Ana perde as aulas
  , Inscrever 1 4                                           -- Ana está suspensa
  , AlterarEstado 1 Suspenso                                -- já estava suspensa
  , NovaAula Pilates 1 Sabado 11 10                         -- Marta não dá Pilates
  , NovaAula Spinning 1 Segunda 18 10                       -- Marta já tem aula a essa hora
  , NovaAula Spinning 1 Quarta 19 0                         -- capacidade 0
  , NovaAula Spinning 1 Quarta 19 12                        -- ok, fica com o id 8
  , RegistarPagamento 7 10 2026                             -- ok, Gabriela paga outubro
  , RegistarPagamento 7 10 2026                             -- repetido
  , RegistarPagamento 8 10 2026                             -- Hugo ainda não era membro
  , RegistarPagamento 2 13 2026                             -- mês 13
  , RegistarPagamento 99 11 2026                            -- membro inexistente
  , MudarPlano 5 Standard                                   -- ok, Eva perde o CrossTraining
  , MudarPlano 5 Standard                                   -- já tem esse plano
  ]

-- | Ginásio com dados corrompidos, para testar 'Validation.validarGinasio'.
-- Tem exatamente 11 problemas.
ginasioInconsistente :: Ginasio
ginasioInconsistente = Ginasio
  { membros =
      [ Membro 1 "Ana Ribeiro" Premium Ativo (Data 2026 1 10)
      , Membro 1 "Duplicado"   Basico  Ativo (Data 2026 2 30)   -- id repetido + data inválida
      , Membro 2 "R2-D2"       Basico  Ativo (Data 2026 3 1)    -- nome inválido
      ]
  , instrutores = [ Instrutor 1 "Marta Sousa" [Spinning] ]
  , aulas =
      [ Aula 1 Yoga     1 Segunda 25 0     -- hora, capacidade, especialidade
      , Aula 2 Spinning 7 Terca   18 10    -- instrutor inexistente
      ]
  , inscricoes = [ Inscricao 1 2, Inscricao 42 1, Inscricao 1 9 ]   -- membro 42 e aula 9 não existem
  , pagamentos = [ Pagamento 1 13 2026 4500, Pagamento 5 1 2026 2000 ]  -- mês 13; membro 5 não existe
  }
