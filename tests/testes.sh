#!/bin/sh
# testes.sh — harness do ARA 375 (sh puro, sem framework).
# Cada verificação roda o núcleo Elm (via Node) e confere um trecho
# exato da saída (âncoras numéricas conferidas antes em Python).
# Sai com 0 se tudo passar, 1 se algo falhar.
set -u
DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$DIR" || exit 1
BIN=./bin/ara375
TOTAL=0
FALHAS=0

# confere <nome> <trecho> <comando...> — espera sucesso e trecho no stdout
confere() {
  nome=$1; trecho=$2; shift 2
  TOTAL=$((TOTAL + 1))
  saida=$("$@" 2>/dev/null)
  codigo=$?
  if [ "$codigo" -ne 0 ]; then
    echo "FALHOU: $nome (código $codigo)"
    FALHAS=$((FALHAS + 1))
    return
  fi
  case "$saida" in
    *"$trecho"*) ;;
    *)
      echo "FALHOU: $nome (não achei: $trecho)"
      FALHAS=$((FALHAS + 1))
      ;;
  esac
}

# confere_texto <nome> <trecho> <texto já capturado>
confere_texto() {
  nome=$1; trecho=$2; texto=$3
  TOTAL=$((TOTAL + 1))
  case "$texto" in
    *"$trecho"*) ;;
    *)
      echo "FALHOU: $nome (não achei: $trecho)"
      FALHAS=$((FALHAS + 1))
      ;;
  esac
}

# confere_codigo <nome> <código esperado> <comando...>
confere_codigo() {
  nome=$1; esperado=$2; shift 2
  TOTAL=$((TOTAL + 1))
  "$@" >/dev/null 2>&1
  codigo=$?
  if [ "$codigo" -ne "$esperado" ]; then
    echo "FALHOU: $nome (código $codigo, esperado $esperado)"
    FALHAS=$((FALHAS + 1))
  fi
}

# versão e demo
confere "versão" "ARA 375 1.0.0" $BIN --version
DEMO=$($BIN demo)
TOTAL=$((TOTAL + 1))
if [ "$DEMO" != "$($BIN demo)" ]; then
  echo "FALHOU: demo determinística"
  FALHAS=$((FALHAS + 1))
fi
confere_texto "demo título" "Emparelhamento estável e mercados de dois lados em Elm" "$DEMO"
confere_texto "demo slogan" "Ninguém quer trocar de quarto" "$DEMO"
confere_texto "demo gs propostas" "Gale–Shapley (moradores propõem): 11 propostas" "$DEMO"
confere_texto "demo gs resultado" "Ana–Fundos · Bia–Varanda · Caio–Suíte · Duda–Mezanino" "$DEMO"
confere_texto "demo ranks" "ranks moradores 4,3,2,2 · quartos 1,1,1,1" "$DEMO"
confere_texto "demo único estável" "único emparelhamento estável" "$DEMO"
confere_texto "demo chegada" "Ana–Suíte · Bia–Mezanino · Caio–Varanda · Duda–Fundos" "$DEMO"
confere_texto "demo bloqueantes" "Duda–Varanda e Duda–Mezanino são pares bloqueantes" "$DEMO"
confere_texto "demo cíclico" "há 3 estáveis: ranks dos moradores" "$DEMO"
confere_texto "demo manipulação proponente" "0 desvios" "$DEMO"
confere_texto "demo manipulação receptor" "1,85% dos mercados têm receptor manipulável" "$DEMO"
confere_texto "demo ttc" "ciclo de três e todos ficam com a" "$DEMO"
confere_texto "demo núcleo" "O resultado está no núcleo" "$DEMO"
confere_texto "demo residência" "Central{Ana,Duda} Norte{Caio} Sul{Bia,Enzo}" "$DEMO"
confere_texto "demo hospitais rurais" "Norte preenche só 1 das 2 vagas em todos" "$DEMO"
confere_texto "demo cotas sem" "sem cota, Bairro{Ana,Bia,Duda}" "$DEMO"
confere_texto "demo cotas com" "com 1 vaga reservada ao grupo B, Bairro{Enzo,Ana,Bia}" "$DEMO"
confere_texto "demo escala propostas" "n=100 → 914,0 propostas" "$DEMO"
confere_texto "demo escala ranks" "rank médio 9,14 para quem propõe contra 13,68" "$DEMO"

# Gale–Shapley detalhado
GS=$($BIN gs)
confere_texto "gs lista ana" "Ana: Suíte > Varanda > Mezanino > Fundos" "$GS"
confere_texto "gs prioridade varanda" "Varanda: Bia > Ana > Duda > Caio" "$GS"
confere_texto "gs passo 1" "1. Ana propõe à Suíte → segura" "$GS"
confere_texto "gs passo 2" "2. Bia propõe à Suíte → rejeitada de cara" "$GS"
confere_texto "gs desbanca" "Duda propõe à Varanda → desbanca Caio" "$GS"
confere_texto "gs passo 11" "11. Ana propõe à Fundos" "$GS"
confere_texto "gs resultado" "Resultado em 11 propostas" "$GS"
confere_texto "gs bloqueantes zero" "Pares bloqueantes: 0 (estável)" "$GS"
confere_texto "gs quartos propõem" "em apenas 4 propostas" "$GS"

# estabilidade
EST=$($BIN estabilidade)
confere_texto "est chegada ranks" "ranks moradores 1,2,1,4 · quartos 4,4,2,2" "$EST"
confere_texto "est chegada bloqueantes" "pares bloqueantes: Duda–Varanda, Duda–Mezanino" "$EST"
confere_texto "est qualquer bloqueante" "pares bloqueantes: Bia–Varanda" "$EST"
confere_texto "est gs estável" "pares bloqueantes: nenhum — estável" "$EST"
confere_texto "est força bruta" "Força bruta nas 24 permutações: 1 emparelhamento estável" "$EST"

# reticulado
RET=$($BIN reticulado)
confere_texto "ret três estáveis" "acha 3 estáveis" "$RET"
confere_texto "ret topo" "ranks moradores 1,1,1 · quartos 3,3,3" "$RET"
confere_texto "ret meio" "ranks moradores 2,2,2 · quartos 2,2,2" "$RET"
confere_texto "ret base" "ranks moradores 3,3,3 · quartos 1,1,1" "$RET"
confere_texto "ret conway" "teorema de Conway" "$RET"
confere_texto "ret ponto único" "o reticulado tem um ponto só" "$RET"

# manipulação
MAN=$($BIN manipulacao)
confere_texto "man exaustivo" "desvios lucrativos do proponente: 0" "$MAN"
confere_texto "man mercados" "46.656" "$MAN"
confere_texto "man verdade" "Verdade:  Ana–Varanda · Bia–Fundos · Caio–Suíte (5 propostas)" "$MAN"
confere_texto "man mentira" "Mentira:  Ana–Suíte · Bia–Fundos · Caio–Varanda (7 propostas)" "$MAN"
confere_texto "man receptor contagem" "864 de 46.656 (1,85%)" "$MAN"
confere_texto "man boston verdade" "Boston, verdade:  Ana–Azul · Bia–Verde · Caio–Rosa" "$MAN"
confere_texto "man boston mentira" "Boston, mentira:  Ana–Azul · Bia–Rosa · Caio–Verde" "$MAN"
confere_texto "man da mentira" "Aceitação diferida, mesma mentira: Ana–Azul · Bia–Verde · Caio–Rosa" "$MAN"

# TTC e casas
TTC=$($BIN ttc)
confere_texto "ttc bilaterais" "Trocas bilaterais vantajosas a partir da dotação: 0" "$TTC"
confere_texto "ttc resultado" "Ana–Suíte · Bia–Mezanino · Caio–Varanda · Duda–Fundos" "$TTC"
confere_texto "ttc ranks" "ranks 1,1,1,1" "$TTC"
confere_texto "ttc núcleo" "O resultado está no núcleo? Sim" "$TTC"
CASAS=$($BIN casas)
confere_texto "casas resultado" "Ana–Suíte · Bia–Mezanino · Caio–Varanda · Duda–Fundos" "$CASAS"
confere_texto "casas ranks" "ranks 2,2,1,4 (soma 9)" "$CASAS"
confere_texto "casas soma ordens" "soma dos ranks varia de 7 a 10" "$CASAS"
confere_texto "casas primeira escolha" "Ana 8 · Bia 8 · Caio 8 · Duda 14" "$CASAS"
confere_texto "casas última escolha" "Ana 4 · Bia 4 · Caio 0 · Duda 5" "$CASAS"

# residência médica
RES=$($BIN residencia)
confere_texto "res residentes propõem" "Central{Ana,Duda} Norte{Caio} Sul{Bia,Enzo} em 5 propostas" "$RES"
confere_texto "res ranks residentes" "ranks dos residentes 1,1,1,1,1" "$RES"
confere_texto "res hospitais propõem" "Central{Bia,Enzo} Norte{Caio} Sul{Ana,Duda} em 10 propostas" "$RES"
confere_texto "res ranks hospitais" "ranks dos residentes 2,2,1,2,2" "$RES"
confere_texto "res três estáveis" "3 emparelhamentos estáveis" "$RES"
confere_texto "res estável do meio" "Central{Ana,Enzo} Norte{Caio} Sul{Bia,Duda}" "$RES"
confere_texto "res norte rural" "preenche 1 das 2 vagas em todos os estáveis" "$RES"

# cotas
COT=$($BIN cotas)
confere_texto "cotas zero" "cota 0: Bairro{Ana,Bia,Duda} Centro{Fábio,Enzo,Caio}" "$COT"
confere_texto "cotas um" "cota 1: Bairro{Enzo,Ana,Bia} Centro{Fábio,Duda,Caio}" "$COT"
confere_texto "cotas dois" "cota 2: Bairro{Enzo,Ana,Bia}" "$COT"
confere_texto "cotas deslocada" "quem cai para o Centro é a Duda" "$COT"

# escala
ESC=$($BIN escala)
confere_texto "escala n10" "n= 10  propostas    26,3  rank quem propõe 2,63  rank quem recebe 3,13" "$ESC"
confere_texto "escala n50" "n= 50  propostas   289,8  rank quem propõe 5,80  rank quem recebe 9,68" "$ESC"
confere_texto "escala n100" "n=100  propostas   914,0  rank quem propõe 9,14  rank quem recebe 13,68" "$ESC"

# gráfico e página
TOTAL=$((TOTAL + 1))
if [ "$($BIN grafico)" != "$(cat assets/grafico.svg)" ]; then
  echo "FALHOU: grafico byte a byte com assets/grafico.svg"
  FALHAS=$((FALHAS + 1))
fi
confere "grafico svg" "<svg xmlns=" $BIN grafico
confere "grafico título" "Rank médio por tamanho do mercado" $BIN grafico
confere "grafico legenda propõe" "quem propõe (n=100: 9,14)" $BIN grafico
confere "grafico legenda recebe" "quem recebe (n=100: 13,68)" $BIN grafico
PAG=$($BIN pagina)
confere_texto "página título" "quadro de avisos da república" "$PAG"
confere_texto "página slogan" "Ninguém quer trocar de quarto" "$PAG"
confere_texto "página resultado" "Ana–Fundos · Bia–Varanda · Caio–Suíte · Duda–Mezanino" "$PAG"
confere_texto "página formulário gs" 'action="/api/gs"' "$PAG"
confere_texto "página formulário cotas" 'action="/api/cotas"' "$PAG"
confere_texto "página localhost" "só 127.0.0.1:3750" "$PAG"

# API JSON
confere "api resumo" '"projeto":"ARA 375"' $BIN api resumo
confere "api resumo propostas" '"propostas":11' $BIN api resumo
confere "api resumo ranks" '"ranksMoradores":[4,3,2,2]' $BIN api resumo
confere "api resumo violações" '"violacoesProponente":0' $BIN api resumo
confere "api resumo manipulável" '"perfisReceptorManipulavel":864' $BIN api resumo
confere "api gs moradores" '"quemPropoe":"moradores"' $BIN api gs moradores
confere "api gs quartos propostas" '"propostas":4' $BIN api gs quartos
confere "api gs bloqueantes" '"paresBloqueantes":0' $BIN api gs moradores
confere "api reticulado" '"estaveisRepublica4x4":1' $BIN api reticulado
confere "api manipulação" '"mercados3x3":46656' $BIN api manipulacao
confere "api ttc núcleo" '"nucleo":true' $BIN api ttc
confere "api ttc bilaterais" '"trocasBilaterais":0' $BIN api ttc
confere "api residência estáveis" '"estaveis":3' $BIN api residencia
confere "api residência ocupação" '"ocupacaoEmTodosOsEstaveis":[[2,1,2],[2,1,2],[2,1,2]]' $BIN api residencia
confere "api cotas um" '"cotaBairro":1' $BIN api cotas 1
confere "api cotas ocupação" '"escola":"Bairro","alunos":["Enzo","Ana","Bia"]' $BIN api cotas 1
confere "api escala n100" '"n":100,"propostasMedia":913.95' $BIN api escala
confere_codigo "api lado inválido sai 2" 2 $BIN api gs errado
confere_codigo "api cota inválida sai 2" 2 $BIN api cotas 9
confere_codigo "api cota texto sai 2" 2 $BIN api cotas x
confere_codigo "api rota desconhecida sai 3" 3 $BIN api nada
confere_codigo "comando desconhecido sai 2" 2 $BIN voar
confere "ajuda" "Uso: ./bin/ara375 <comando>" $BIN ajuda

echo "$((TOTAL - FALHAS))/$TOTAL testes passaram"
[ "$FALHAS" -eq 0 ]
