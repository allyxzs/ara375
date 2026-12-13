# ARA 375 — Emparelhamento estável e mercados de dois lados em Elm

![logo](assets/logo.svg)

**Ninguém quer trocar de quarto**

![demo](assets/demo.gif)

Um agente de emparelhamento estável e desenho de mercado escrito em
**Elm** (só `elm/core` e `elm/json`, sem outras dependências). Ele
roda o algoritmo de Gale–Shapley (aceitação diferida) nos dois
sentidos, procura pares bloqueantes, enumera todos os
emparelhamentos estáveis por força bruta, testa se vale mentir na
lista de preferências — em **todos** os 46.656 mercados 3×3, sem
amostragem —, troca quartos com dono pelo TTC, aloca residentes em
hospitais com vagas, reserva vagas por cota e mede quem ganha
quando o mercado cresce.

A identidade visual é a do quadro de avisos de uma república
estudantil: quadro de cortiça, bilhetes pautados presos com
percevejos coloridos, post-its com as listas de preferência e um
recado rosa no canto — *pares bloqueantes: 0, estável!*

![print](assets/print.png)

## O que ele calcula

| Pergunta | Resposta do ARA 375 |
|---|---|
| Quem fica com qual quarto na república? | Gale–Shapley com os moradores propondo: 11 propostas até Ana–Fundos, Bia–Varanda, Caio–Suíte, Duda–Mezanino. Ranks dos moradores 4,3,2,2; dos quartos 1,1,1,1. É o **único** emparelhamento estável — e a Ana fica com a última escolha. Estável não é sinônimo de justo. |
| E por ordem de chegada? | Ana–Suíte, Bia–Mezanino, Caio–Varanda, Duda–Fundos parece melhor, mas Duda–Varanda e Duda–Mezanino são pares bloqueantes: trocariam por conta própria e o arranjo desmancharia. |
| Quantos estáveis pode haver? | No mercado cíclico 3×3 são 3, com ranks (1,1,1), (2,2,2) e (3,3,3) para os moradores. Quem propõe escolhe o extremo do reticulado de Conway. |
| Vale mentir na lista? | Para quem propõe, nunca: **0 desvios lucrativos** em todos os 46.656 mercados 3×3 (Dubins–Freedman/Roth). Para quem recebe, às vezes: em 864 mercados (1,85%) algum receptor manipula — a Varanda reordena a lista e sobe de Ana (2ª) para Caio (1ª). No mecanismo de Boston, até quem se candidata manipula. |
| E trocar quartos que já têm dono? | TTC: Ana→Suíte, Bia→Mezanino, Caio→Varanda formam um ciclo de três e todos ficam com a 1ª escolha, sem nenhuma troca bilateral vantajosa. O resultado está no núcleo (conferido por força bruta em todas as coalizões). |
| Sem dono, quem pega o quê? | Ditadura serial na ordem do sorteio: ranks 2,2,1,4. Nas 24 ordens possíveis, a soma dos ranks varia de 7 a 10 — a ordem é o destino. |
| Residência médica com vagas? | Vagas 2,2,2 e 5 residentes: residentes propondo, sai Central{Ana,Duda} Norte{Caio} Sul{Bia,Enzo} em 5 propostas, todos na 1ª escolha. Há 3 estáveis e o Norte preenche só 1 das 2 vagas em **todos** (teorema dos hospitais rurais). |
| Cotas mudam o quê? | Escola do Bairro, 3 vagas: sem cota, Bairro{Ana,Bia,Duda}; com 1 vaga reservada ao grupo B, Bairro{Enzo,Ana,Bia} e a Duda cai para o Centro. Cota 2 não muda nada: o outro cotista prefere o Centro. |
| Quem ganha num mercado grande? | Média de 20 mercados aleatórios com n=100: 913,95 propostas, rank médio **9,14** para quem propõe contra **13,68** para quem recebe. Propor é poder. |

![gráfico](assets/grafico.svg)

## Como rodar

Pré-requisitos: **Elm 0.19.1** e **Node** (qualquer versão recente).
O binário oficial do Elm está em
<https://guide.elm-lang.org/install/elm.html>; o lançador também
aceita um binário local em `~/elm-ara375/elm` (sem instalar nada no
sistema) ou o caminho em `$ELM`.

O Elm compila para JavaScript, então o programa é um
`Platform.worker` *headless*: `src/Main.elm` recebe os argumentos da
linha de comando como *flags* e responde por uma porta
(`{ texto, codigo, erro }`); `src/executar.js` é o adaptador mínimo
que roda esse worker no Node, imprime o texto e sai com o código.
Toda a matemática — e também os textos, a página, o gráfico e o
JSON — é gerada pelo núcleo Elm; o JavaScript só faz a ponte com o
terminal. Na primeira execução, o lançador compila o núcleo para
`build/main.js` (a primeira compilação também baixa `elm/core` e
`elm/json` de package.elm-lang.org, salvo se já houver cache).

```sh
chmod +x bin/ara375
./bin/ara375 demo        # compila na primeira execução
make test                # 106 verificações
make serve               # quadro de avisos em http://127.0.0.1:3750/
```

## Comandos

```text
$ ./bin/ara375 --version
ARA 375 1.0.0
```

```text
$ ./bin/ara375 demo
ARA 375 — Emparelhamento estável e mercados de dois lados em Elm
Ninguém quer trocar de quarto

[1] A república: 4 moradores, 4 quartos, listas de preferência
    Ana: Suíte > Varanda > Mezanino > Fundos
    Bia: Suíte > Mezanino > Varanda > Fundos
    Caio: Varanda > Suíte > Fundos > Mezanino
    Duda: Varanda > Mezanino > Suíte > Fundos
    Gale–Shapley (moradores propõem): 11 propostas
    Ana–Fundos · Bia–Varanda · Caio–Suíte · Duda–Mezanino
    ranks moradores 4,3,2,2 · quartos 1,1,1,1 — único emparelhamento estável
    (Ana fica com a última escolha: estável não é sinônimo de justo)

[2] Por ordem de chegada seria Ana–Suíte · Bia–Mezanino · Caio–Varanda · Duda–Fundos,
    mas Duda–Varanda e Duda–Mezanino são pares bloqueantes:
    trocariam por conta própria e o arranjo desmancharia.

[3] No mercado cíclico 3×3 há 3 estáveis: ranks dos moradores
    (1,1,1), (2,2,2) e (3,3,3). Quem propõe escolhe o extremo.

[4] Mentir compensa? Para quem propõe, nunca: 0 desvios
    lucrativos em todos os 46.656 mercados 3×3. Para quem recebe,
    às vezes: a Varanda reordena a lista e sobe de Ana (2ª)
    para Caio (1ª) — 1,85% dos mercados têm receptor manipulável.

[5] TTC (troca de quartos com dono): Ana→Suíte, Bia→Mezanino,
    Caio→Varanda formam um ciclo de três e todos ficam com a
    1ª escolha — sem nenhuma troca bilateral vantajosa.
    Duda fica no Fundos. O resultado está no núcleo.

[6] Residência médica (vagas 2,2,2): residentes propõem e em 5 propostas
    sai Central{Ana,Duda} Norte{Caio} Sul{Bia,Enzo}. Há 3 estáveis
    e o Norte preenche só 1 das 2 vagas em todos (hospitais rurais).

[7] Cotas na escola do Bairro (3 vagas): sem cota, Bairro{Ana,Bia,Duda}
    com 1 vaga reservada ao grupo B, Bairro{Enzo,Ana,Bia}.

[8] Escala (média de 20 mercados aleatórios): n=100 → 914,0 propostas,
    rank médio 9,14 para quem propõe contra 13,68 para quem
    recebe. Propor é poder.
```

| Comando | O que faz |
|---|---|
| `demo` | o passeio acima (determinístico) |
| `gs` | Gale–Shapley na república, proposta a proposta, com desbancadas |
| `estabilidade` | pares bloqueantes: ordem de chegada × arranjo qualquer × Gale–Shapley |
| `reticulado` | todos os estáveis do mercado cíclico 3×3 e os extremos |
| `manipulacao` | mentir compensa? exaustivo 3×3, exemplo do receptor e Boston |
| `ttc` | troca de quartos com dono (top trading cycles) e o núcleo |
| `casas` | ditadura serial e o peso da ordem do sorteio (24 ordens) |
| `residencia` | muitos-para-um nos dois sentidos, 3 estáveis, hospitais rurais |
| `cotas` | aceitação diferida com reserva de vagas (cota 0, 1 e 2) |
| `escala` | mercados aleatórios de n=10 a n=100, média de 20 sementes |
| `grafico` | SVG do rank médio por tamanho do mercado (stdout) |
| `pagina` | HTML do quadro de avisos (stdout) |
| `api <nome> [parâmetro]` | JSON (ver abaixo) |
| `ajuda` | lista de comandos |
| `--version` | `ARA 375 1.0.0` |

Comando desconhecido sai com código 2 e mensagem no stderr.

## Web e API

`make serve` sobe um despachante Python (só stdlib) em
**127.0.0.1:3750** — só localhost, nada exposto para a rede. Ele não
calcula nada: chama `bin/ara375 pagina|api ...` e devolve o que o
núcleo Elm gerou. Parâmetro inválido → 400, rota desconhecida →
404, método diferente de GET → 405.

| Rota | Resposta |
|---|---|
| `GET /` | quadro de avisos (HTML gerado pelo núcleo) |
| `GET /api/resumo` | JSON com os números principais |
| `GET /api/gs?lado=moradores\|quartos` | Gale–Shapley com quem propõe |
| `GET /api/reticulado` | os 3 estáveis do mercado cíclico |
| `GET /api/manipulacao` | exaustivo 3×3: violações e receptores manipuláveis |
| `GET /api/ttc` | resultado do TTC, trocas bilaterais e núcleo |
| `GET /api/residencia` | os dois sentidos e a ocupação em todos os estáveis |
| `GET /api/cotas?cota=0\|1\|2` | alocação dos alunos com a cota dada |
| `GET /api/escala` | médias por tamanho de mercado |

```text
$ ./bin/ara375 api gs moradores
{"quemPropoe":"moradores","pares":[{"proponente":"Ana","parceiro":"Fundos"},...],"propostas":11,"ranksMoradores":[4,3,2,2],"ranksQuartos":[1,1,1,1],"paresBloqueantes":0}
```

## Testes

```sh
make test
# 106/106 testes passaram
```

O harness (`tests/testes.sh`, sh puro) roda o núcleo Elm e confere
trechos exatos das saídas: resultados, ranks, contagens exaustivas
(0 violações, 864 mercados manipuláveis), ocupação dos hospitais,
cotas, escala, gráfico byte a byte com `assets/grafico.svg`, página
e API JSON, além dos códigos de saída de erro. As âncoras numéricas
foram conferidas antes numa implementação independente em Python —
inclusive a sequência do gerador pseudoaleatório da escala (LCG
clássico módulo 2³², cujos produtos cabem num inteiro exato de 53
bits, então Elm/JS e Python geram os mesmos mercados).

## Estrutura

```text
ara375/
├── assets/            logo.svg · demo.gif · print.png · grafico.svg
├── bin/ara375         lançador sh (acha o Elm, compila, roda com Node)
├── elm.json           dependências: só elm/core e elm/json
├── src/
│   ├── Emparelhamento.elm   núcleo: GS, estabilidade, reticulado,
│   │                        exaustivo 3×3, TTC, serial, Boston,
│   │                        muitos-para-um, cotas, escala
│   ├── Main.elm             instâncias, textos, página, gráfico, API
│   ├── executar.js          adaptador Node do Platform.worker
│   └── servidor.py          despachante HTTP 127.0.0.1:3750
├── tests/testes.sh    106 verificações
├── tools/make_gifs.py gera demo.gif e print.png (PIL)
├── Makefile           build · test · demo · grafico · serve · clean
├── CHANGELOG.md
└── LICENSE            MIT
```

Linguagem principal: Elm.

## Ressalvas

- **Preferências estritas e completas.** Nada de empates nem de
  "prefiro ficar sem quarto": todo mundo ranqueia todo mundo. Com
  listas incompletas o Gale–Shapley continua funcionando (quem
  esgota a lista fica sem par), mas as instâncias daqui são
  completas para a aritmética ficar limpa.
- **Quarto não tem preferência.** As "prioridades dos quartos" são
  a leitura de mercado de dois lados da história da república:
  antiguidade, quem paga mais, quem já morava lá. No casamento
  clássico de Gale–Shapley, são as preferências do outro lado.
- **Casais quebram a existência.** Na residência médica real há
  casais que se candidatam juntos, e aí pode não existir
  emparelhamento estável (é NP-difícil até decidir). O NRMP usa a
  variante de Roth–Peranson, que acha um estável quando ele existe
  na prática. Aqui, residentes individuais.
- **Força bruta é para n pequeno.** Enumerar todos os estáveis é
  fatorial; o reticulado completo só aparece no 3×3 (e a conferência
  do núcleo do TTC, no 4×4). Para n=100, só o Gale–Shapley roda —
  que é justamente a graça do algoritmo.
- **A escala é média de 20 mercados** com sementes fixas 375..394:
  determinística e reproduzível, mas não é um teorema. Os valores
  teóricos (rank de quem propõe ~ ln n) são assintóticos.
- **Elm precisa de Node para rodar** e de rede na primeira
  compilação (para baixar `elm/core` e `elm/json`), salvo cache
  local de pacotes. Depois de compilado, `build/main.js` roda
  offline.

## Licença

MIT — ver [LICENSE](LICENSE).
