module Emparelhamento exposing
    ( Evento(..)
    , ResultadoGS
    , ResultadoMuitos
    , ResultadoTTC
    , boston
    , daCotas
    , ditaduraSerial
    , em
    , emOu
    , escala
    , estavel
    , galeShapley
    , gsMuitos
    , gsMuitosHospitais
    , nucleoOk
    , otimoReceptores
    , paresBloqueantes
    , perfisReceptorManipulavel
    , posicao
    , rank
    , ranksProponentes
    , ranksReceptores
    , subconjuntos
    , todosEstaveis
    , todosEstaveisMuitos
    , trocasBilaterais
    , ttc
    , violacoesProponente
    )

{-| Núcleo do ARA 375: emparelhamento estável e mercados de dois lados.

Tudo aqui é função pura sobre listas de preferências. Convenções:

  - agentes e objetos são índices `Int` (0, 1, 2, ...);
  - `prefs !! i` é a lista de preferências do agente `i`, da mais
    querida para a menos querida, sem empates;
  - um emparelhamento é `List Int`: na posição `p`, o parceiro do
    proponente `p` (ou `-1`, quando ele fica sem par).

O módulo implementa Gale–Shapley (aceitação diferida) nos dois
sentidos, verificação de estabilidade por pares bloqueantes, a
enumeração de todos os emparelhamentos estáveis por força bruta
(para `n` pequeno, é o reticulado de Conway), a verificação
exaustiva de que proponente não ganha mentindo (e de que receptor
às vezes ganha), TTC (top trading cycles) para troca de casas com
dotação, ditadura serial, o mecanismo de Boston, aceitação diferida
muitos-para-um (residência médica, com o teorema dos hospitais
rurais conferido por enumeração) e aceitação diferida com cotas
(função de escolha com reserva de vagas). Por fim, um gerador
pseudoaleatório determinístico mede o algoritmo em escala.

-}

import Array exposing (Array)



-- UTILIDADES DE LISTA -------------------------------------------------


{-| Elemento na posição `i`, se existir. -}
em : Int -> List a -> Maybe a
em i lista =
    lista |> List.drop i |> List.head


{-| Elemento na posição `i`, ou um padrão quando fora da lista. -}
emOu : a -> Int -> List a -> a
emOu padrao i lista =
    em i lista |> Maybe.withDefault padrao


{-| Troca o elemento na posição `i`. -}
trocaEm : Int -> a -> List a -> List a
trocaEm i novo lista =
    List.indexedMap
        (\j atual ->
            if j == i then
                novo

            else
                atual
        )
        lista


{-| Posição (0 = primeiro) de um valor numa lista; -1 se ausente. -}
posicao : a -> List a -> Int
posicao alvo lista =
    let
        busca i restantes =
            case restantes of
                [] ->
                    -1

                x :: resto ->
                    if x == alvo then
                        i

                    else
                        busca (i + 1) resto
    in
    busca 0 lista


{-| Posição 1-based: rank 1 é a primeira escolha. -}
rank : List Int -> Int -> Int
rank preferencias objeto =
    posicao objeto preferencias + 1


indices : Int -> List Int
indices n =
    List.range 0 (n - 1)


{-| Todas as permutações de uma lista (força bruta para n pequeno). -}
permutacoes : List a -> List (List a)
permutacoes lista =
    case lista of
        [] ->
            [ [] ]

        x :: resto ->
            List.concatMap (insereEmTudo x) (permutacoes resto)


insereEmTudo : a -> List a -> List (List a)
insereEmTudo x lista =
    case lista of
        [] ->
            [ [ x ] ]

        y :: resto ->
            (x :: lista) :: List.map (\l -> y :: l) (insereEmTudo x resto)


{-| Todos os subconjuntos de uma lista. -}
subconjuntos : List a -> List (List a)
subconjuntos lista =
    case lista of
        [] ->
            [ [] ]

        x :: resto ->
            let
                sem =
                    subconjuntos resto
            in
            sem ++ List.map (\s -> x :: s) sem


{-| Produto cartesiano de listas de opções (atribuições possíveis). -}
produto : List (List a) -> List (List a)
produto listas =
    case listas of
        [] ->
            [ [] ]

        opcoes :: resto ->
            List.concatMap
                (\opcao -> List.map (\cauda -> opcao :: cauda) (produto resto))
                opcoes



-- GALE–SHAPLEY --------------------------------------------------------


{-| Um passo da aceitação diferida, para a trilha do comando `gs`. -}
type Evento
    = Aceita Int Int
    | Rejeita Int Int
    | Desbanca Int Int Int


type alias ResultadoGS =
    { parceiro : List Int
    , propostas : Int
    , trilha : List Evento
    }


{-| Matriz de ranks dos receptores: `ranks !! r !! p` é a posição do
proponente `p` na lista do receptor `r` (0 = favorito). Pré-calcular
evita procurar na lista a cada proposta.
-}
matrizRanks : List (List Int) -> List (List Int)
matrizRanks prefs =
    List.map
        (\lista -> List.map (\p -> posicao p lista) (indices (List.length lista)))
        prefs


{-| Gale–Shapley com os proponentes propondo: devolve o
emparelhamento estável ótimo para os proponentes, o número de
propostas feitas e a trilha completa (quem propôs, quem aceitou,
quem foi desbancado). A fila é FIFO: quem é rejeitado volta para o
fim da fila. O resultado final não depende da ordem da fila — só o
número de propostas poderia mudar, e nem ele muda neste exemplo.
-}
galeShapley : List (List Int) -> List (List Int) -> ResultadoGS
galeShapley prefsP prefsR =
    gsComRanks prefsP (matrizRanks prefsR)


gsComRanks : List (List Int) -> List (List Int) -> ResultadoGS
gsComRanks prefsP ranksR =
    let
        n =
            List.length prefsP

        m =
            List.length ranksR

        prefsArr =
            Array.fromList (List.map Array.fromList prefsP)

        ranksArr =
            Array.fromList (List.map Array.fromList ranksR)

        pega arr i =
            Array.get i arr |> Maybe.withDefault -1

        -- fila FIFO como par (frente, trás invertida): empurrar e
        -- tirar são O(1) amortizado, mesmo com n = 100
        passo filaFrente filaTras proxima parceiroP parceiroR propostas trilha combustivel =
            case filaFrente of
                [] ->
                    case List.reverse filaTras of
                        [] ->
                            { parceiro = Array.toList parceiroP
                            , propostas = propostas
                            , trilha = List.reverse trilha
                            }

                        frente ->
                            passo frente [] proxima parceiroP parceiroR propostas trilha combustivel

                p :: resto ->
                    if combustivel <= 0 then
                        { parceiro = Array.toList parceiroP
                        , propostas = propostas
                        , trilha = List.reverse trilha
                        }

                    else
                        let
                            k =
                                pega proxima p

                            r =
                                Array.get p prefsArr
                                    |> Maybe.andThen (Array.get k)
                                    |> Maybe.withDefault -1

                            atual =
                                pega parceiroR r

                            rankDe quem =
                                Array.get r ranksArr
                                    |> Maybe.andThen (Array.get quem)
                                    |> Maybe.withDefault 999

                            proxima2 =
                                Array.set p (k + 1) proxima
                        in
                        if r < 0 then
                            passo resto filaTras proxima2 parceiroP parceiroR
                                (propostas + 1) trilha (combustivel - 1)

                        else if atual < 0 then
                            passo resto filaTras proxima2
                                (Array.set p r parceiroP)
                                (Array.set r p parceiroR)
                                (propostas + 1)
                                (Aceita p r :: trilha)
                                (combustivel - 1)

                        else if rankDe p < rankDe atual then
                            passo resto (atual :: filaTras) proxima2
                                (parceiroP |> Array.set atual -1 |> Array.set p r)
                                (Array.set r p parceiroR)
                                (propostas + 1)
                                (Desbanca p r atual :: trilha)
                                (combustivel - 1)

                        else
                            passo resto (p :: filaTras) proxima2 parceiroP parceiroR
                                (propostas + 1)
                                (Rejeita p r :: trilha)
                                (combustivel - 1)
    in
    passo (indices n) []
        (Array.repeat n 0)
        (Array.repeat n -1)
        (Array.repeat m -1)
        0
        []
        (n * m + 5)


{-| O outro extremo do reticulado: receptores propondo. Devolve o
emparelhamento na mesma convenção (parceiro de cada proponente),
ótimo para os receptores e péssimo para os proponentes.
-}
otimoReceptores : List (List Int) -> List (List Int) -> ResultadoGS
otimoReceptores prefsP prefsR =
    let
        invertido =
            galeShapley prefsR prefsP

        parceiro =
            List.map
                (\p -> posicao p invertido.parceiro)
                (indices (List.length prefsP))
    in
    { parceiro = parceiro
    , propostas = invertido.propostas
    , trilha = invertido.trilha
    }



-- ESTABILIDADE --------------------------------------------------------


{-| Pares bloqueantes de um emparelhamento: `(p, r)` tais que `p`
prefere `r` ao parceiro atual **e** `r` prefere `p` ao parceiro
atual. Se existe um par desses, os dois têm motivo para largar os
parceiros e ficar juntos — o emparelhamento não se sustenta.
-}
paresBloqueantes : List (List Int) -> List (List Int) -> List Int -> List (Int, Int)
paresBloqueantes prefsP prefsR parceiro =
    let
        n =
            List.length prefsP

        parceiroDeR r =
            posicao r parceiro

        bloqueia p r =
            emOu -1 p parceiro
                /= r
                && posicao r (emOu [] p prefsP)
                < posicao (emOu -1 p parceiro) (emOu [] p prefsP)
                && posicao p (emOu [] r prefsR)
                < posicao (parceiroDeR r) (emOu [] r prefsR)
    in
    List.concatMap
        (\p -> List.filterMap (\r -> if bloqueia p r then Just ( p, r ) else Nothing) (indices n))
        (indices n)


{-| Estável = nenhum par bloqueante. -}
estavel : List (List Int) -> List (List Int) -> List Int -> Bool
estavel prefsP prefsR parceiro =
    List.isEmpty (paresBloqueantes prefsP prefsR parceiro)


{-| Todos os emparelhamentos estáveis, por força bruta sobre as
`n!` permutações. Para `n` pequeno é o reticulado inteiro: o ótimo
dos proponentes é o topo, o ótimo dos receptores é a base, e o
encontro (meet) de dois estáveis — cada proponente com o melhor dos
dois parceiros — também é estável.
-}
todosEstaveis : List (List Int) -> List (List Int) -> List (List Int)
todosEstaveis prefsP prefsR =
    permutacoes (indices (List.length prefsP))
        |> List.filter (estavel prefsP prefsR)


{-| Rank (1 = primeira escolha) que cada proponente obtém. -}
ranksProponentes : List (List Int) -> List Int -> List Int
ranksProponentes prefsP parceiro =
    List.indexedMap (\p r -> rank (emOu [] p prefsP) r) parceiro


{-| Rank que cada receptor obtém. -}
ranksReceptores : List (List Int) -> List Int -> List Int
ranksReceptores prefsR parceiro =
    List.indexedMap
        (\r lista -> rank lista (posicao r parceiro))
        prefsR



-- MANIPULAÇÃO ESTRATÉGICA (EXAUSTIVO, n = 3) --------------------------


{-| As 6 ordens possíveis de 3 elementos, codificadas como índice
0..5. A verificação exaustiva roda Gale–Shapley cerca de um milhão
de vezes (46.656 mercados × desvios), então ela usa uma versão
especializada para n = 3 com tuplas de inteiros em vez das listas
genéricas — mesmo algoritmo, sem alocação de listas no caminho
quente. `ordemEscolha o k` é o k-ésimo elemento da ordem `o`;
`ordemRank o x` é a posição de `x` na ordem `o`.
-}
ordemEscolha : Int -> Int -> Int
ordemEscolha ordem k =
    case ( ordem, k ) of
        ( 0, 0 ) -> 0
        ( 0, 1 ) -> 1
        ( 0, _ ) -> 2
        ( 1, 0 ) -> 0
        ( 1, 1 ) -> 2
        ( 1, _ ) -> 1
        ( 2, 0 ) -> 1
        ( 2, 1 ) -> 0
        ( 2, _ ) -> 2
        ( 3, 0 ) -> 1
        ( 3, 1 ) -> 2
        ( 3, _ ) -> 0
        ( 4, 0 ) -> 2
        ( 4, 1 ) -> 0
        ( 4, _ ) -> 1
        ( 5, 0 ) -> 2
        ( 5, 1 ) -> 1
        ( _, _ ) -> 0


ordemRank : Int -> Int -> Int
ordemRank ordem x =
    case ( ordem, x ) of
        ( 0, 0 ) -> 0
        ( 0, 1 ) -> 1
        ( 0, _ ) -> 2
        ( 1, 0 ) -> 0
        ( 1, 2 ) -> 1
        ( 1, _ ) -> 2
        ( 2, 1 ) -> 0
        ( 2, 0 ) -> 1
        ( 2, _ ) -> 2
        ( 3, 1 ) -> 0
        ( 3, 2 ) -> 1
        ( 3, _ ) -> 2
        ( 4, 2 ) -> 0
        ( 4, 0 ) -> 1
        ( 4, _ ) -> 2
        ( 5, 2 ) -> 0
        ( 5, 1 ) -> 1
        ( _, _ ) -> 2


pega3 : Int -> ( Int, Int, Int ) -> Int
pega3 i ( a, b, c ) =
    case i of
        0 -> a
        1 -> b
        _ -> c


troca3 : Int -> Int -> ( Int, Int, Int ) -> ( Int, Int, Int )
troca3 i v ( a, b, c ) =
    case i of
        0 -> ( v, b, c )
        1 -> ( a, v, c )
        _ -> ( a, b, v )


{-| Gale–Shapley 3×3 especializado: preferências como tupla de
índices de ordem, resultado como tupla (parceiro de cada proponente).
-}
gs3 : ( Int, Int, Int ) -> ( Int, Int, Int ) -> ( Int, Int, Int )
gs3 prefsP prefsR =
    let
        passo fila proxima parceiroP parceiroR =
            case fila of
                [] ->
                    parceiroP

                p :: resto ->
                    let
                        k =
                            pega3 p proxima

                        r =
                            ordemEscolha (pega3 p prefsP) k

                        atual =
                            pega3 r parceiroR

                        proxima2 =
                            troca3 p (k + 1) proxima
                    in
                    if atual < 0 then
                        passo resto proxima2
                            (troca3 p r parceiroP)
                            (troca3 r p parceiroR)

                    else if ordemRank (pega3 r prefsR) p < ordemRank (pega3 r prefsR) atual then
                        passo (resto ++ [ atual ]) proxima2
                            (parceiroP |> troca3 atual -1 |> troca3 p r)
                            (troca3 r p parceiroR)

                    else
                        passo (resto ++ [ p ]) proxima2 parceiroP parceiroR
    in
    passo [ 0, 1, 2 ] ( 0, 0, 0 ) ( -1, -1, -1 ) ( -1, -1, -1 )


{-| Perfil de um lado (3 agentes) a partir de um número 0..215:
os dígitos em base 6 são os índices de ordem de cada agente.
216 perfis por lado, 216 × 216 = 46.656 mercados 3×3 — todos eles,
sem amostragem.
-}
perfil3 : Int -> ( Int, Int, Int )
perfil3 codigo =
    ( modBy 6 codigo
    , modBy 6 (codigo // 6)
    , codigo // 36
    )


{-| Quantas vezes o proponente 0 consegue um parceiro melhor (pela
lista verdadeira dele) declarando uma lista falsa, somando todos os
46.656 mercados 3×3 e todas as 5 listas falsas possíveis. Por
simetria entre proponentes, conferir o proponente 0 basta. O teorema
de Dubins–Freedman/Roth diz que o total é zero: quem propõe não
ganha mentindo na aceitação diferida. É função (não constante) para
só rodar quando o comando pede.
-}
violacoesProponente : () -> Int
violacoesProponente () =
    List.foldl
        (\codigoP totalP ->
            List.foldl
                (\codigoR total ->
                    total + desviosProponente (perfil3 codigoP) (perfil3 codigoR)
                )
                totalP
                (List.range 0 215)
        )
        0
        (List.range 0 215)


desviosProponente : ( Int, Int, Int ) -> ( Int, Int, Int ) -> Int
desviosProponente ( o0, o1, o2 ) prefsR =
    let
        verdade =
            gs3 ( o0, o1, o2 ) prefsR

        rankVerdade =
            ordemRank o0 (pega3 0 verdade)
    in
    List.range 0 5
        |> List.filter (\alt -> alt /= o0)
        |> List.filter
            (\alt ->
                ordemRank o0 (pega3 0 (gs3 ( alt, o1, o2 ) prefsR))
                    < rankVerdade
            )
        |> List.length


{-| Em quantos dos 46.656 mercados 3×3 algum receptor consegue um
parceiro melhor declarando uma lista falsa (truncar ou reordenar).
Diferente dos proponentes, receptores **podem** manipular — é o
outro lado do teorema de Roth: nenhum mecanismo estável é à prova
de estratégia para todo mundo.
-}
perfisReceptorManipulavel : () -> Int
perfisReceptorManipulavel () =
    List.foldl
        (\codigoP totalP ->
            List.foldl
                (\codigoR total ->
                    if receptorManipula (perfil3 codigoP) (perfil3 codigoR) then
                        total + 1

                    else
                        total
                )
                totalP
                (List.range 0 215)
        )
        0
        (List.range 0 215)


receptorManipula : ( Int, Int, Int ) -> ( Int, Int, Int ) -> Bool
receptorManipula prefsP prefsR =
    let
        verdade =
            gs3 prefsP prefsR

        parceiroDe r resultado =
            if pega3 0 resultado == r then
                0

            else if pega3 1 resultado == r then
                1

            else
                2

        manipula r =
            let
                ordemVerdade =
                    pega3 r prefsR

                rankVerdade =
                    ordemRank ordemVerdade (parceiroDe r verdade)
            in
            List.range 0 5
                |> List.filter (\alt -> alt /= ordemVerdade)
                |> List.any
                    (\alt ->
                        ordemRank ordemVerdade
                            (parceiroDe r (gs3 prefsP (troca3 r alt prefsR)))
                            < rankVerdade
                    )
    in
    List.any manipula [ 0, 1, 2 ]



-- TTC: TROCA DE CASAS COM DOTAÇÃO -------------------------------------


type alias ResultadoTTC =
    { resultado : List Int
    , rodadas : List (List (List Int))
    }


{-| Top trading cycles (Shapley–Scarf): cada morador aponta para o
dono do quarto favorito ainda disponível; todo ciclo dirigido se
resolve de uma vez (cada um fica com o quarto para o qual apontou)
e sai do mercado. `dono !! q` é o dono inicial do quarto `q`.
O resultado está no núcleo: nenhuma coalizão consegue realocar os
próprios quartos e deixar todo mundo pelo menos tão bem e alguém
melhor. Também é à prova de estratégia.
-}
ttc : List (List Int) -> List Int -> ResultadoTTC
ttc prefs dono =
    let
        n =
            List.length prefs

        rodada restantes resultado rodadas =
            if List.isEmpty restantes then
                { resultado = resultado, rodadas = List.reverse rodadas }

            else
                let
                    favorito i =
                        emOu [] i prefs
                            |> List.filter (\q -> List.member (emOu -1 q dono) restantes)
                            |> List.head
                            |> Maybe.withDefault -1

                    aponta i =
                        emOu -1 (favorito i) dono

                    ciclos =
                        ciclosDaRodada restantes aponta

                    resolvidos =
                        List.concat ciclos

                    novoResultado =
                        List.foldl
                            (\i acc -> trocaEm i (favorito i) acc)
                            resultado
                            resolvidos

                    novosRestantes =
                        List.filter (\i -> not (List.member i resolvidos)) restantes
                in
                rodada novosRestantes novoResultado (ciclos :: rodadas)
    in
    rodada (indices n) (List.repeat n -1) []


{-| Ciclos dirigidos do grafo "aponta para" restrito aos restantes.
Cada nó tem grau de saída 1, então sempre há pelo menos um ciclo.
-}
ciclosDaRodada : List Int -> (Int -> Int) -> List (List Int)
ciclosDaRodada restantes aponta =
    let
        caminha caminho atual =
            if List.member atual caminho then
                List.drop (posicao atual caminho) caminho

            else
                caminha (caminho ++ [ atual ]) (aponta atual)

        coleta visitados pendentes ciclos =
            case pendentes of
                [] ->
                    List.reverse ciclos

                i :: resto ->
                    if List.member i visitados then
                        coleta visitados resto ciclos

                    else
                        let
                            ciclo =
                                caminha [] i

                            -- marca o caminho inteiro como visitado
                            caminho =
                                caminhoAteCiclo i aponta []
                        in
                        coleta (visitados ++ caminho) resto (ciclo :: ciclos)
    in
    coleta [] restantes []


caminhoAteCiclo : Int -> (Int -> Int) -> List Int -> List Int
caminhoAteCiclo atual aponta caminho =
    if List.member atual caminho then
        caminho

    else
        caminhoAteCiclo (aponta atual) aponta (caminho ++ [ atual ])


{-| Trocas bilaterais vantajosas a partir da dotação inicial: pares
que, trocando só entre si, melhoram os dois. Pode não haver nenhuma
e ainda assim existir um ciclo de três que melhora todo mundo — é
exatamente aí que o TTC ganha da negociação par a par.
-}
trocasBilaterais : List (List Int) -> List Int -> List (Int, Int)
trocasBilaterais prefs dono =
    let
        n =
            List.length prefs

        quartoDe i =
            posicao i dono

        vantajosa i j =
            posicao (quartoDe j) (emOu [] i prefs)
                < posicao (quartoDe i) (emOu [] i prefs)
                && posicao (quartoDe i) (emOu [] j prefs)
                < posicao (quartoDe j) (emOu [] j prefs)
    in
    List.concatMap
        (\i ->
            List.filterMap
                (\j ->
                    if vantajosa i j then
                        Just ( i, j )

                    else
                        Nothing
                )
                (List.range (i + 1) (n - 1))
        )
        (indices n)


{-| O resultado está no núcleo? Confere por força bruta todas as
coalizões e todas as realocações dos quartos que elas possuem.
-}
nucleoOk : List (List Int) -> List Int -> List Int -> Bool
nucleoOk prefs dono resultado =
    let
        n =
            List.length prefs

        quartoDe i =
            posicao i dono

        bloqueia coalizao =
            let
                quartos =
                    List.map quartoDe coalizao
            in
            permutacoes quartos
                |> List.any
                    (\alocacao ->
                        let
                            pares =
                                List.map2 Tuple.pair coalizao alocacao

                            naoPiora ( i, q ) =
                                posicao q (emOu [] i prefs)
                                    <= posicao (emOu -1 i resultado) (emOu [] i prefs)

                            melhora ( i, q ) =
                                posicao q (emOu [] i prefs)
                                    < posicao (emOu -1 i resultado) (emOu [] i prefs)
                        in
                        List.all naoPiora pares && List.any melhora pares
                    )
    in
    subconjuntos (indices n)
        |> List.filter (\s -> not (List.isEmpty s))
        |> List.all (\s -> not (bloqueia s))



-- ALOCAÇÃO SEM DOTAÇÃO: DITADURA SERIAL E BOSTON ----------------------


{-| Ditadura serial: na ordem dada, cada um pega o quarto favorito
ainda livre. É eficiente de Pareto e à prova de estratégia, mas a
ordem decide quase tudo — quem vem por último fica com a sobra.
-}
ditaduraSerial : List (List Int) -> List Int -> List Int
ditaduraSerial prefs ordem =
    let
        n =
            List.length prefs

        passo i ( livres, resultado ) =
            let
                escolha =
                    emOu [] i prefs
                        |> List.filter (\q -> List.member q livres)
                        |> List.head
                        |> Maybe.withDefault -1
            in
            ( List.filter (\q -> q /= escolha) livres
            , trocaEm i escolha resultado
            )
    in
    List.foldl passo ( indices n, List.repeat n -1 ) ordem
        |> Tuple.second


{-| Mecanismo de Boston (aceitação imediata): em cada rodada, cada
aluno se candidata à sua k-ésima escolha; a escola aceita
definitivamente, por prioridade, até lotar. Quem perde espera a
próxima rodada — e as vagas boas já foram. É manipulável: vale
declarar uma escola menos disputada em primeiro lugar.
`prioridades !! e` é a ordem de prioridade da escola `e`.
-}
boston : List (List Int) -> List (List Int) -> List Int
boston prefs prioridades =
    let
        n =
            List.length prefs

        rodada k resultado ocupadas =
            if k >= n then
                resultado

            else
                let
                    candidaturas =
                        indices n
                            |> List.filter (\i -> emOu -1 i resultado < 0)
                            |> List.filterMap
                                (\i ->
                                    let
                                        escola =
                                            emOu -1 k (emOu [] i prefs)
                                    in
                                    if escola >= 0 && not (List.member escola ocupadas) then
                                        Just ( i, escola )

                                    else
                                        Nothing
                                )

                    escolas =
                        indices n

                    vencedores =
                        List.filterMap
                            (\escola ->
                                candidaturas
                                    |> List.filter (\( _, e ) -> e == escola)
                                    |> List.map Tuple.first
                                    |> List.sortBy
                                        (\i -> posicao i (emOu [] escola prioridades))
                                    |> List.head
                                    |> Maybe.map (\i -> ( i, escola ))
                            )
                            escolas

                    novoResultado =
                        List.foldl
                            (\( i, e ) acc -> trocaEm i e acc)
                            resultado
                            vencedores

                    novasOcupadas =
                        ocupadas ++ List.map Tuple.second vencedores
                in
                rodada (k + 1) novoResultado novasOcupadas
    in
    rodada 0 (List.repeat n -1) []



-- MUITOS-PARA-UM: RESIDÊNCIA MÉDICA -----------------------------------


type alias ResultadoMuitos =
    { atribuicao : List Int
    , ocupacao : List (List Int)
    , propostas : Int
    , trilha : List ( Int, Int, List Int )
    }


{-| Aceitação diferida muitos-para-um com os residentes propondo:
cada hospital segura, das propostas recebidas, as melhores até o
número de vagas e rejeita o resto (que propõe ao próximo hospital da
lista). É o algoritmo do NRMP americano. A trilha registra
`(residente, hospital, rejeitados)`.
-}
gsMuitos : List (List Int) -> List (List Int) -> List Int -> ResultadoMuitos
gsMuitos prefsRes prefsHosp vagas =
    let
        nRes =
            List.length prefsRes

        nHosp =
            List.length vagas

        estadoInicial =
            { fila = indices nRes
            , proxima = List.repeat nRes 0
            , segurados = List.repeat nHosp []
            , propostas = 0
            , trilha = []
            , combustivel = nRes * nHosp + 5
            }

        passo estado =
            case estado.fila of
                [] ->
                    estado

                r :: resto ->
                    if estado.combustivel <= 0 then
                        estado

                    else
                        let
                            k =
                                emOu 0 r estado.proxima

                            h =
                                emOu -1 k (emOu [] r prefsRes)
                        in
                        if h < 0 then
                            passo
                                { estado
                                    | fila = resto
                                    , proxima = trocaEm r (k + 1) estado.proxima
                                    , combustivel = estado.combustivel - 1
                                    , trilha = ( r, -1, [] ) :: estado.trilha
                                }

                        else
                            let
                                pool =
                                    (emOu [] h estado.segurados ++ [ r ])
                                        |> List.sortBy
                                            (\x -> posicao x (emOu [] h prefsHosp))

                                ficam =
                                    List.take (emOu 0 h vagas) pool

                                rejeitados =
                                    List.drop (emOu 0 h vagas) pool
                            in
                            passo
                                { estado
                                    | fila = resto ++ rejeitados
                                    , proxima = trocaEm r (k + 1) estado.proxima
                                    , segurados = trocaEm h ficam estado.segurados
                                    , propostas = estado.propostas + 1
                                    , combustivel = estado.combustivel - 1
                                    , trilha = ( r, h, rejeitados ) :: estado.trilha
                                }

        final =
            passo estadoInicial

        atribuicao =
            List.map
                (\r ->
                    indices nHosp
                        |> List.filter (\h -> List.member r (emOu [] h final.segurados))
                        |> List.head
                        |> Maybe.withDefault -1
                )
                (indices nRes)
    in
    { atribuicao = atribuicao
    , ocupacao = final.segurados
    , propostas = final.propostas
    , trilha = List.reverse final.trilha
    }


{-| O sentido contrário: hospitais propondo (cada um propõe, na sua
ordem, até preencher as vagas; cada residente segura a melhor
proposta recebida até aqui). Dá o estável ótimo para os hospitais.
-}
gsMuitosHospitais :
    List (List Int)
    -> List (List Int)
    -> List Int
    -> { atribuicao : List Int, propostas : Int }
gsMuitosHospitais prefsRes prefsHosp vagas =
    let
        nRes =
            List.length prefsRes

        nHosp =
            List.length vagas

        -- uma varredura: cada hospital com vaga propõe ao próximo da lista
        varredura estado =
            List.foldl
                (\h est ->
                    proporAteLotar prefsRes prefsHosp vagas h est
                )
                estado
                (indices nHosp)

        repete estado =
            let
                novo =
                    varredura estado
            in
            if novo.propostas == estado.propostas then
                novo

            else
                repete novo

        final =
            repete
                { segurado = List.repeat nRes -1
                , proxima = List.repeat nHosp 0
                , propostas = 0
                }
    in
    { atribuicao = final.segurado, propostas = final.propostas }


proporAteLotar :
    List (List Int)
    -> List (List Int)
    -> List Int
    -> Int
    -> { segurado : List Int, proxima : List Int, propostas : Int }
    -> { segurado : List Int, proxima : List Int, propostas : Int }
proporAteLotar prefsRes prefsHosp vagas h estado =
    let
        ocupadas =
            List.length (List.filter (\x -> x == h) estado.segurado)

        k =
            emOu 0 h estado.proxima

        r =
            emOu -1 k (emOu [] h prefsHosp)
    in
    if ocupadas >= emOu 0 h vagas || r < 0 then
        estado

    else
        let
            atual =
                emOu -1 r estado.segurado

            aceita =
                atual < 0
                    || posicao h (emOu [] r prefsRes)
                    < posicao atual (emOu [] r prefsRes)

            novo =
                { estado
                    | proxima = trocaEm h (k + 1) estado.proxima
                    , propostas = estado.propostas + 1
                    , segurado =
                        if aceita then
                            trocaEm r h estado.segurado

                        else
                            estado.segurado
                }
        in
        proporAteLotar prefsRes prefsHosp vagas h novo


{-| Todos os emparelhamentos estáveis muitos-para-um, por força
bruta sobre as atribuições possíveis (residente sem vaga = -1).
Serve para conferir o teorema dos hospitais rurais: em todo estável,
cada hospital preenche o mesmo número de vagas e o conjunto de
residentes alocados é o mesmo.
-}
todosEstaveisMuitos :
    List (List Int)
    -> List (List Int)
    -> List Int
    -> List (List Int)
todosEstaveisMuitos prefsRes prefsHosp vagas =
    let
        nRes =
            List.length prefsRes

        nHosp =
            List.length vagas

        opcoes =
            List.repeat nRes (List.range -1 (nHosp - 1))

        ocupacao atribuicao h =
            List.filter (\r -> emOu -1 r atribuicao == h) (indices nRes)

        respeitaVagas atribuicao =
            List.all
                (\h -> List.length (ocupacao atribuicao h) <= emOu 0 h vagas)
                (indices nHosp)

        bloqueia atribuicao r h =
            let
                atual =
                    emOu -1 r atribuicao

                prefere =
                    atual < 0
                        || posicao h (emOu [] r prefsRes)
                        < posicao atual (emOu [] r prefsRes)

                hospitalAceita =
                    List.length (ocupacao atribuicao h) < emOu 0 h vagas
                        || List.any
                            (\x ->
                                posicao r (emOu [] h prefsHosp)
                                    < posicao x (emOu [] h prefsHosp)
                            )
                            (ocupacao atribuicao h)
            in
            prefere && hospitalAceita

        estavelMuitos atribuicao =
            respeitaVagas atribuicao
                && List.all
                    (\r ->
                        List.all (\h -> not (bloqueia atribuicao r h)) (indices nHosp)
                    )
                    (indices nRes)
    in
    produto opcoes |> List.filter estavelMuitos



-- COTAS: ACEITAÇÃO DIFERIDA COM RESERVA DE VAGAS ----------------------


{-| Aceitação diferida em que a função de escolha de cada escola
reserva vagas: primeiro entram os melhores candidatos do grupo
cotista até a cota, depois as vagas restantes são preenchidas por
prioridade geral. Com cota zero, é a aceitação diferida comum.
`grupoB !! a` diz se o aluno `a` é do grupo cotista.
-}
daCotas :
    List (List Int)
    -> List (List Int)
    -> List Int
    -> List Int
    -> List Bool
    -> { atribuicao : List Int, ocupacao : List (List Int) }
daCotas prefsAlunos prioridades vagas cotas grupoB =
    let
        nAlunos =
            List.length prefsAlunos

        nEscolas =
            List.length vagas

        escolhe escola candidatos =
            let
                porPrioridade =
                    List.sortBy
                        (\a -> posicao a (emOu [] escola prioridades))
                        candidatos

                cota =
                    emOu 0 escola cotas

                capacidade =
                    emOu 0 escola vagas

                cotistas =
                    porPrioridade
                        |> List.filter (\a -> emOu False a grupoB)
                        |> List.take cota

                resto =
                    porPrioridade
                        |> List.filter (\a -> not (List.member a cotistas))
                        |> List.take (capacidade - List.length cotistas)
            in
            cotistas ++ resto

        passo estado =
            case estado.fila of
                [] ->
                    estado

                a :: restoDaFila ->
                    let
                        k =
                            emOu 0 a estado.proxima

                        escola =
                            emOu -1 k (emOu [] a prefsAlunos)
                    in
                    if escola < 0 || estado.combustivel <= 0 then
                        passo
                            { estado
                                | fila = restoDaFila
                                , proxima = trocaEm a (k + 1) estado.proxima
                                , combustivel = estado.combustivel - 1
                            }

                    else
                        let
                            pool =
                                emOu [] escola estado.segurados ++ [ a ]

                            ficam =
                                escolhe escola pool

                            rejeitados =
                                List.filter (\x -> not (List.member x ficam)) pool
                        in
                        passo
                            { estado
                                | fila = restoDaFila ++ rejeitados
                                , proxima = trocaEm a (k + 1) estado.proxima
                                , segurados = trocaEm escola ficam estado.segurados
                                , combustivel = estado.combustivel - 1
                            }

        final =
            passo
                { fila = indices nAlunos
                , proxima = List.repeat nAlunos 0
                , segurados = List.repeat nEscolas []
                , combustivel = nAlunos * nEscolas + 5
                }

        atribuicao =
            List.map
                (\a ->
                    indices nEscolas
                        |> List.filter (\e -> List.member a (emOu [] e final.segurados))
                        |> List.head
                        |> Maybe.withDefault -1
                )
                (indices nAlunos)
    in
    { atribuicao = atribuicao, ocupacao = final.segurados }



-- ESCALA: MERCADOS ALEATÓRIOS DETERMINÍSTICOS --------------------------


{-| LCG clássico (Numerical Recipes): `x ← 1664525·x + 1013904223
(mod 2^32)`. O produto cabe num inteiro exato de 53 bits
(1664525 × 2^32 ≈ 7,2×10^15 < 2^53), então a sequência é idêntica
em Elm/JS e na conferência em Python — nada de ponto flutuante
traiçoeiro. Determinístico: mesma semente, mesmo mercado.
-}
proximoAleatorio : Int -> Int
proximoAleatorio x =
    modBy 4294967296 (1664525 * x + 1013904223)


{-| Fisher–Yates com a semente encadeada: devolve a permutação de
`0..n-1` e a semente seguinte.
-}
embaralha : Int -> Int -> ( List Int, Int )
embaralha n semente =
    let
        troca i j arr =
            let
                a =
                    Array.get i arr |> Maybe.withDefault -1

                b =
                    Array.get j arr |> Maybe.withDefault -1
            in
            arr |> Array.set i b |> Array.set j a

        passo i ( arr, s ) =
            if i <= 0 then
                ( Array.toList arr, s )

            else
                let
                    s2 =
                        proximoAleatorio s

                    j =
                        modBy (i + 1) s2
                in
                passo (i - 1) ( troca i j arr, s2 )
    in
    passo (n - 1) ( Array.fromList (indices n), semente )


{-| Preferências aleatórias dos dois lados (2n listas embaralhadas
em sequência a partir da semente).
-}
prefsAleatorias : Int -> Int -> ( List (List Int), List (List Int) )
prefsAleatorias n semente =
    let
        gera quantas s acc =
            if quantas <= 0 then
                ( List.reverse acc, s )

            else
                let
                    ( lista, s2 ) =
                        embaralha n s
                in
                gera (quantas - 1) s2 (lista :: acc)

        ( todas, _ ) =
            gera (2 * n) semente []
    in
    ( List.take n todas, List.drop n todas )


{-| Médias em 20 mercados aleatórios de tamanho `n` (sementes
375..394): propostas feitas e rank médio de cada lado quando os
proponentes propõem. Quem propõe fica com rank médio perto de
`ln n`; quem recebe, bem pior — a assimetria clássica do algoritmo.
-}
escala :
    Int
    -> { propostas : Float, rankProponentes : Float, rankReceptores : Float }
escala n =
    let
        sementes =
            List.range 375 394

        soma semente acc =
            let
                ( prefsP, prefsR ) =
                    prefsAleatorias n semente

                resultado =
                    galeShapley prefsP prefsR

                somaP =
                    List.sum (ranksProponentes prefsP resultado.parceiro)

                somaR =
                    List.sum (ranksReceptores prefsR resultado.parceiro)
            in
            { propostas = acc.propostas + resultado.propostas
            , somaP = acc.somaP + somaP
            , somaR = acc.somaR + somaR
            }

        total =
            List.foldl soma { propostas = 0, somaP = 0, somaR = 0 } sementes

        mercados =
            toFloat (List.length sementes)
    in
    { propostas = toFloat total.propostas / mercados
    , rankProponentes = toFloat total.somaP / (mercados * toFloat n)
    , rankReceptores = toFloat total.somaR / (mercados * toFloat n)
    }
