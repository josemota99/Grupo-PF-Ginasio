# Gestão de Ginásio — Programação Funcional (Haskell)

Projeto semestral de grupo de **Programação Funcional** (UTAD, Licenciatura em Engenharia Informática).
Este repositório está na **Fase 2 — Lógica funcional e transformação de dados**.

## Grupo

| Nº | Nome |
|----|------|
| al2025157657 | José Mota |
| al2025166979 | Simão Dias |
| al2025169084 | Rui Monteiro |

## Descrição do projeto

Sistema de gestão de um ginásio que permite:

- registar **membros**, cada um com um **plano** (Básico, Standard, Premium) e um **estado** (Ativo, Suspenso, Cancelado), mudar de plano e de estado;
- criar **aulas** de várias modalidades, com instrutor, dia, hora e capacidade;
- **inscrever** membros em aulas e cancelar inscrições, respeitando as regras de negócio;
- **registar pagamentos** mensais e acompanhar receita recebida/prevista, dívidas e taxa de cobrança;
- obter **estatísticas e rankings** (ocupação das aulas, modalidades mais procuradas, carga dos instrutores);
- **validar** a consistência de todos os dados.

**Utilizadores previstos:** rececionista/gestor do ginásio.

### Regras de negócio

| Regra | Onde |
|-------|------|
| Mensalidade: Básico 20 €, Standard 30 €, Premium 45 € | `Domain.precoMensal` |
| Básico só acede a Musculação; Standard a tudo exceto CrossTraining; Premium a tudo | `Domain.planoPermite` |
| Só membros **ativos** se podem inscrever; sem inscrições repetidas nem acima da capacidade | `Domain.inscrever` |
| Um membro que deixa de estar ativo perde as inscrições (os lugares ficam livres) | `Domain.alterarEstado` |
| Ao mudar de plano, perdem-se as inscrições em aulas que o novo plano não permite | `Domain.mudarPlano` |
| O instrutor tem de ter a especialidade da aula e não pode ter duas aulas à mesma hora | `Domain.adicionarAula` |
| O valor pago é sempre a mensalidade do plano; sem pagamentos repetidos nem de meses anteriores à inscrição | `Domain.registarPagamento` |
| Em dívida = ativo, já era membro nesse mês e não pagou esse mês | `Estatisticas.membrosEmDivida` |
| Receita prevista = recebida + em dívida | `Estatisticas.receitaPrevista` |
| Nomes, datas (incl. anos bissextos), meses, horas e capacidades são validados | `Validation` |

## Requisitos

- [GHC](https://www.haskell.org/ghc/) 9.4 ou superior e [cabal-install](https://www.haskell.org/cabal/) 3.8 ou superior
  (a forma mais simples de instalar é o [GHCup](https://www.haskell.org/ghcup/)).
- Não são usadas bibliotecas externas: apenas `base`.

## Compilar, executar e testar

Na pasta do projeto:

```bash
cabal update          # só na primeira vez
cabal build           # compila tudo
cabal run ginasio     # corre a demonstração
cabal test            # corre os testes automáticos
```

Alternativa sem cabal (a partir da pasta do projeto):

```bash
ghc -isrc -outputdir build -o ginasio app/Main.hs && ./ginasio
ghc -isrc -outputdir build -o spec test/Spec.hs && ./spec
```

> **Windows:** se os acentos aparecerem trocados no terminal, correr `chcp 65001` antes de executar.

## Estrutura do projeto

```
Grupo-PF-Ginasio/
├── README.md
├── cabal.project
├── ginasio.cabal
├── src/
│   ├── Model.hs         -- tipos de dados (entidades, Operacao, Erro)
│   ├── Util.hs          -- funções genéricas de ordem superior (ordenar, contar, somar, ...)
│   ├── Validation.hs    -- validação de valores e da consistência do ginásio (Either)
│   ├── Domain.hs        -- regras de negócio: pesquisas (Maybe) e operações (Either)
│   ├── Estatisticas.hs  -- receitas, dívidas, contagens e rankings (pipelines)
│   ├── Format.hs        -- texto legível: euros, datas, nomes com acentos, mensagens de erro
│   ├── Relatorio.hs     -- relatórios completos como [String], sem IO
│   └── SampleData.hs    -- dados de teste: casos normais, limite e de erro
├── app/
│   └── Main.hs          -- demonstração (único módulo com IO)
└── test/
    └── Spec.hs          -- 184 testes automáticos
```

Dependências entre módulos (nenhum módulo de `src/` faz IO):

```
Model         tipos (não depende de nenhum outro módulo)
Util          HOF genéricas (não conhece o domínio)
Validation    ← Model, Util
Domain        ← Model, Util, Validation
Estatisticas  ← Model, Util, Domain
Format        ← Model, Domain
Relatorio     ← Domain, Estatisticas, Format, Validation
Main          ← Relatorio, SampleData        (único módulo com IO)
```

## Modelo de domínio

```
Ginasio ──┬── [Membro]      (id, nome, Plano, Estado, Data de inscrição)
          ├── [Instrutor]   (id, nome, [Modalidade])
          ├── [Aula]        (id, Modalidade, instrutor, DiaSemana, hora, capacidade)
          ├── [Inscricao]   (membro, aula)        -- relação N-para-N
          └── [Pagamento]   (membro, mês, ano, valor em cêntimos)

Operacao = NovoMembro | NovaAula | AlterarEstado | MudarPlano
         | Inscrever | CancelarInscricao | RegistarPagamento

Erro     = MembroInexistente | AulaCheia | PlanoSemAcesso | ... (20 casos)
```

Decisões de modelação:

- **Valores em cêntimos (`Int`)** para evitar erros de vírgula flutuante; `Format.formatarEuros` trata da apresentação.
- **`Plano`, `Estado`, `Modalidade` e `DiaSemana` são tipos algébricos** com `Enum` e `Bounded`, o que permite percorrer todos os valores com `[minBound .. maxBound]` (ex.: contagens por plano/estado).
- **Relações por identificador** (`aulaInstrutor`, `inscMembro`, `inscAula`, `pagMembro`), como numa base de dados relacional; `Validation.validarGinasio` verifica que todas as referências existem.
- **Estado imutável:** `Ginasio` é um valor; as operações devolvem um novo `Ginasio` em vez de alterar o anterior.
- **Operações como dados (`Operacao`):** uma operação é um valor que pode ser guardado numa lista, mostrado e aplicado com `Domain.aplicar`. Na Fase 3 os comandos do menu e as linhas de um ficheiro serão convertidos para `Operacao`.
- **Erros como dados (`Erro`):** cada motivo de recusa é um construtor com a informação relevante (ex.: `PlanoSemAcesso Basico Spinning`), em vez de uma `String`. Assim os testes comparam erros exatos e a mensagem para o utilizador é gerada num só sítio (`Format.descreverErro`).

## O que a Fase 2 cobre

| Requisito da Fase 2 | Como está coberto |
|---------------------|-------------------|
| **Funcionalidades** — maioria da lógica de domínio | Criar membros e aulas, inscrever/cancelar, suspender/reativar, mudar de plano, registar pagamentos, validação, estatísticas e rankings |
| **HOF** — funções de ordem superior | `Util` (`ordenarPor`, `ordenarPorChave`, `contarSe`, `somarPor`, `atualizarSe`), `Domain.procurarPorId`, `Domain.proximoId` recebem funções como argumento |
| **Pipelines** — `map`, `filter`, folds, composição | `Domain` e `Estatisticas` (ex.: `receitaPrevista`, `membrosDoPlano`, `aulasDoMembro`, `rankingOcupacao`, `popularidadeModalidades`); `aplicarTodas` e `aplicarLote` são folds sobre operações |
| **Erros** — `Maybe` e/ou `Either` | Pesquisas devolvem `Maybe`; operações e validações devolvem `Either Erro`; `taxaCobranca` e `taxaOcupacao` devolvem `Maybe Double` para evitar divisões por zero |
| **Testes** — casos normais, limite e de erro | `test/Spec.hs`: 184 testes; os 20 construtores de `Erro` são todos testados |
| **Dados de teste** | `SampleData`: `ginasioExemplo` (normal + limites), `tentativasExemplo`, `operacoesExemplo` (23 operações, 15 inválidas) e `ginasioInconsistente` (11 problemas) |
| **Arquitetura** — separação lógica/IO | Todo o texto é construído em `Relatorio` (puro); `Main` só imprime |
| **Documentação** | Este README e comentários de documentação em todos os módulos |

### Exemplos: da recursão (Fase 1) às funções de ordem superior (Fase 2)

```haskell
-- Fase 1: recursão explícita
receitaDoMes :: Int -> Int -> [Pagamento] -> Centimos
receitaDoMes _ _ [] = 0
receitaDoMes mes ano (p : ps)
  | pagMes p == mes && pagAno p == ano = pagValor p + receitaDoMes mes ano ps
  | otherwise                          = receitaDoMes mes ano ps

-- Fase 2: pipeline filter + fold
receitaDoMes :: Int -> Int -> [Pagamento] -> Centimos
receitaDoMes mes ano = somarPor pagValor . filter (\p -> pagMes p == mes && pagAno p == ano)
```

```haskell
-- Fase 1: Maybe — sabia-se que falhou, mas não porquê
inscrever :: Id -> Id -> Ginasio -> Maybe Ginasio

-- Fase 2: Either — cada passo pode falhar com um erro concreto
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
```

```haskell
-- Aplicar uma lista de operações é um fold com (>>=):
-- Right g >>= op1 >>= op2 >>= ...   (o primeiro erro interrompe tudo)
aplicarTodas :: [Operacao] -> Ginasio -> Either Erro Ginasio
aplicarTodas ops g = foldl (>>=) (Right g) (map aplicar ops)
```

A recursão explícita mantém-se onde é a solução natural: `Util.ordenarPor` (merge sort, dividir para conquistar, parametrizado pela função de comparação) e `Util.repetidos`.

## Tratamento de erros

| Situação | Tipo usado | Exemplo |
|----------|------------|---------|
| Pesquisa que pode não encontrar nada | `Maybe` | `procurarMembro :: Id -> [Membro] -> Maybe Membro` |
| Operação que pode ser recusada | `Either Erro` | `registarPagamento 8 10 2026 g == Left (PagamentoAntesDaInscricao 8 10 2026)` |
| Validação de um valor | `Either Erro` | `validarData (Data 2026 2 29) == Left (DataInvalida ...)` |
| Validação de todos os dados de uma vez | `[Erro]` | `validarGinasio` junta todos os problemas em vez de parar no primeiro |
| Cálculo que pode dividir por zero | `Maybe Double` | `taxaCobranca` num ginásio sem receita prevista devolve `Nothing` |

Há duas formas de aplicar várias operações:

- `aplicarTodas`: comporta-se como uma **transação**, porque o primeiro erro cancela tudo;
- `aplicarLote`: **ignora as operações que falham** e regista o resultado de cada uma.

## Testes

`cabal test` corre 184 testes, organizados por módulo:

- **Casos normais:** pesquisas, inscrições válidas, receitas e contagens com os dados de exemplo.
- **Casos limite:**
  - listas e ginásio vazios;
  - aula com capacidade 1;
  - membro inscrito no último dia do mês;
  - 29 de fevereiro em anos bissextos e não bissextos;
  - horas 0/23 e meses 1/12;
  - empates nos rankings (a ordenação é estável).
- **Situações de erro:** cada motivo de recusa (`AulaCheia`, `PlanoSemAcesso`, `MembroNaoAtivo`, `JaInscrito`, `ConflitoHorario`, `PagamentoDuplicado`, …) e o ginásio com dados corrompidos.
- **Invariantes:**
  - `recebida + em dívida == prevista` em vários meses, antes e depois do lote;
  - depois do lote nenhuma aula ultrapassa a capacidade e os dados continuam consistentes.

## Evolução desde a Fase 1

- Funções reescritas com `map`, `filter`, folds e composição; criado o módulo `Util` com HOF genéricas.
- `inscrever` passou de `Maybe` para `Either Erro`, com o motivo exato da recusa.
- Novas operações:
  - `adicionarAula`, `alterarEstado`, `mudarPlano`, `cancelarInscricao`, `registarPagamento`;
  - o tipo `Operacao` com `aplicar`, `aplicarTodas` e `aplicarLote`.
- Os instrutores passaram a ser usados: verificação da especialidade e de conflitos de horário, e o nome aparece no horário.
- Corrigido: a receita prevista de outubro contava um membro que só entrou em novembro.
- Corrigido: suspender ou cancelar um membro não libertava os lugares das aulas.
- Corrigido: era possível aceitar pagamentos parciais ou repetidos (agora o valor vem do plano).
- Ordenação por nome sem distinção de maiúsculas e acentos ("Álvaro" antes de "Bruno").
- Nomes com acentos na saída ("Básico", "Musculação", "Terça").
- Validação de nomes, datas, meses, horas e capacidades, e verificação da consistência global (`validarGinasio`).
- Relatórios construídos de forma pura em `Relatorio`; o `Main` só imprime.

## Próximos passos

- **Fase 3:**
  - leitura e escrita dos dados em ficheiros, com parsing para os tipos do `Model` e validação com `Validation`;
  - menu textual em que cada comando é convertido numa `Operacao`;
  - gravação dos relatórios em ficheiro;
  - relatório final em `docs/` e defesa.
