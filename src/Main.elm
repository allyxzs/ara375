port module Main exposing (main)

{-| ARA 375 — Emparelhamento estável e mercados de dois lados em Elm.

Programa headless (`Platform.worker`): recebe os argumentos da linha
de comando como flags (lista de strings) e devolve pela porta
`saida` um objeto `{ texto, codigo, erro }`. Quem executa é o Node
(`src/executar.js`), que imprime o texto e sai com o código. Toda a
matemática mora em `Emparelhamento.elm`; aqui ficam as instâncias
com nome, os textos, a página-quadro de avisos, o gráfico e a API.
-}

import Emparelhamento as E
import Json.Decode as D
import Json.Encode as Enc
import Platform


port saida : Enc.Value -> Cmd msg


main : Program D.Value () ()
main =
    Platform.worker
        { init =
            \flags ->
                let
                    args =
                        D.decodeValue (D.list D.string) flags
                            |> Result.withDefault []

                    resposta =
                        despacha args
                in
                ( ()
                , saida
                    (Enc.object
                        [ ( "texto", Enc.string resposta.texto )
                        , ( "codigo", Enc.int resposta.codigo )
                        , ( "erro", Enc.bool resposta.erro )
                        ]
                    )
                )
        , update = \_ modelo -> ( modelo, Cmd.none )
        , subscriptions = \_ -> Sub.none
        }


type alias Resposta =
    { texto : String, codigo : Int, erro : Bool }


ok : String -> Resposta
ok texto =
    { texto = texto, codigo = 0, erro = False }


despacha : List String -> Resposta
despacha args =
    case args of
        [] ->
            ok (textoAjuda ())

        [ "--version" ] ->
            ok "ARA 375 1.0.0\n"

        [ "versao" ] ->
            ok "ARA 375 1.0.0\n"

        [ "demo" ] ->
            ok (textoDemo ())

        [ "gs" ] ->
            ok (textoGS ())

        [ "estabilidade" ] ->
            ok (textoEstabilidade ())

        [ "reticulado" ] ->
            ok (textoReticulado ())

        [ "manipulacao" ] ->
            ok (textoManipulacao ())

        [ "ttc" ] ->
            ok (textoTTC ())

        [ "casas" ] ->
            ok (textoCasas ())

        [ "residencia" ] ->
            ok (textoResidencia ())

        [ "cotas" ] ->
            ok (textoCotas ())

        [ "escala" ] ->
            ok (textoEscala ())

        [ "grafico" ] ->
            ok (textoGrafico ())

        [ "pagina" ] ->
            ok (textoPagina ())

        [ "ajuda" ] ->
            ok (textoAjuda ())

        [ "--help" ] ->
            ok (textoAjuda ())

        [ "-h" ] ->
            ok (textoAjuda ())

        "api" :: resto ->
            despachaApi resto

        comando :: _ ->
            { texto =
                "comando desconhecido: "
                    ++ comando
                    ++ "\nrode `./bin/ara375 ajuda` para ver os comandos\n"
            , codigo = 2
            , erro = True
            }



-- INSTÂNCIAS COM NOME -------------------------------------------------


moradores : List String
moradores =
    [ "Ana", "Bia", "Caio", "Duda" ]


quartos : List String
quartos =
    [ "Varanda", "Fundos", "Suíte", "Mezanino" ]


{-| Preferências dos moradores sobre os quartos (índices em `quartos`). -}
prefsMoradores : List (List Int)
prefsMoradores =
    [ [ 2, 0, 3, 1 ] -- Ana:  Suíte > Varanda > Mezanino > Fundos
    , [ 2, 3, 0, 1 ] -- Bia:  Suíte > Mezanino > Varanda > Fundos
    , [ 0, 2, 1, 3 ] -- Caio: Varanda > Suíte > Fundos > Mezanino
    , [ 0, 3, 2, 1 ] -- Duda: Varanda > Mezanino > Suíte > Fundos
    ]


{-| Preferências dos quartos sobre os moradores (índices em `moradores`).

Sim, quarto não tem preferência — leia como a prioridade que a
república atribui a cada quarto (antiguidade, quem paga mais, quem
já morava lá). No mercado de casamento clássico, são as preferências
do outro lado.
-}
prefsQuartos : List (List Int)
prefsQuartos =
    [ [ 1, 0, 3, 2 ] -- Varanda:  Bia > Ana > Duda > Caio
    , [ 0, 2, 1, 3 ] -- Fundos:   Ana > Caio > Bia > Duda
    , [ 2, 0, 1, 3 ] -- Suíte:    Caio > Ana > Bia > Duda
    , [ 3, 1, 0, 2 ] -- Mezanino: Duda > Bia > Ana > Caio
    ]


{-| Mercado cíclico 3×3: o exemplo em que o reticulado tem três
andares e os dois extremos são opostos.
-}
prefsCiclicoP : List (List Int)
prefsCiclicoP =
    [ [ 0, 1, 2 ], [ 1, 2, 0 ], [ 2, 0, 1 ] ]


prefsCiclicoR : List (List Int)
prefsCiclicoR =
    [ [ 1, 2, 0 ], [ 2, 0, 1 ], [ 0, 1, 2 ] ]


{-| Exemplo de manipulação pelo receptor: a Varanda (receptor 0)
reordena a lista e melhora de parceiro.
-}
prefsManipP : List (List Int)
prefsManipP =
    [ [ 0, 1, 2 ] -- Ana:  Varanda > Suíte > Fundos
    , [ 0, 1, 2 ] -- Bia:  Varanda > Suíte > Fundos
    , [ 1, 0, 2 ] -- Caio: Suíte > Varanda > Fundos
    ]


prefsManipR : List (List Int)
prefsManipR =
    [ [ 2, 0, 1 ] -- Varanda: Caio > Ana > Bia
    , [ 0, 2, 1 ] -- Suíte:   Ana > Caio > Bia
    , [ 0, 1, 2 ] -- Fundos:  Ana > Bia > Caio
    ]


{-| TTC: cada morador já tem um quarto (dotação) e quer trocar.
`donoTTC !! q` é o dono inicial do quarto `q`.
-}
donoTTC : List Int
donoTTC =
    [ 0, 3, 1, 2 ] -- Varanda da Ana, Fundos da Duda, Suíte da Bia, Mezanino do Caio


prefsTTC : List (List Int)
prefsTTC =
    [ [ 2, 0, 3, 1 ] -- Ana (Varanda):  Suíte > Varanda > Mezanino > Fundos
    , [ 3, 2, 0, 1 ] -- Bia (Suíte):    Mezanino > Suíte > Varanda > Fundos
    , [ 0, 3, 2, 1 ] -- Caio (Mezanino): Varanda > Mezanino > Suíte > Fundos
    , [ 1, 0, 3, 2 ] -- Duda (Fundos):  Fundos > Varanda > Mezanino > Suíte
    ]


{-| Ditadura serial: quartos vagos, sem dotação. -}
prefsSerial : List (List Int)
prefsSerial =
    [ [ 0, 2, 3, 1 ] -- Ana:  Varanda > Suíte > Mezanino > Fundos
    , [ 0, 3, 2, 1 ] -- Bia:  Varanda > Mezanino > Suíte > Fundos
    , [ 0, 2, 1, 3 ] -- Caio: Varanda > Suíte > Fundos > Mezanino
    , [ 2, 0, 3, 1 ] -- Duda: Suíte > Varanda > Mezanino > Fundos
    ]


escolasBoston : List String
escolasBoston =
    [ "Azul", "Verde", "Rosa" ]


{-| Boston: todos querem Azul > Verde > Rosa; as prioridades giram. -}
prefsBoston : List (List Int)
prefsBoston =
    [ [ 0, 1, 2 ], [ 0, 1, 2 ], [ 0, 1, 2 ] ]


prioridadesBoston : List (List Int)
prioridadesBoston =
    [ [ 0, 1, 2 ] -- Azul:  Ana > Bia > Caio
    , [ 1, 2, 0 ] -- Verde: Bia > Caio > Ana
    , [ 2, 0, 1 ] -- Rosa:  Caio > Ana > Bia
    ]


residentes : List String
residentes =
    [ "Ana", "Bia", "Caio", "Duda", "Enzo" ]


hospitais : List String
hospitais =
    [ "Central", "Norte", "Sul" ]


vagasHospitais : List Int
vagasHospitais =
    [ 2, 2, 2 ]


prefsResidentes : List (List Int)
prefsResidentes =
    [ [ 0, 2, 1 ] -- Ana:  Central > Sul > Norte
    , [ 2, 0, 1 ] -- Bia:  Sul > Central > Norte
    , [ 1, 2, 0 ] -- Caio: Norte > Sul > Central
    , [ 0, 2, 1 ] -- Duda: Central > Sul > Norte
    , [ 2, 0, 1 ] -- Enzo: Sul > Central > Norte
    ]


prefsHospitais : List (List Int)
prefsHospitais =
    [ [ 4, 1, 0, 2, 3 ] -- Central: Enzo > Bia > Ana > Caio > Duda
    , [ 1, 3, 4, 0, 2 ] -- Norte:   Bia > Duda > Enzo > Ana > Caio
    , [ 3, 2, 0, 1, 4 ] -- Sul:     Duda > Caio > Ana > Bia > Enzo
    ]


alunos : List String
alunos =
    [ "Ana", "Bia", "Caio", "Duda", "Enzo", "Fábio" ]


escolasCotas : List String
escolasCotas =
    [ "Bairro", "Centro" ]


vagasEscolas : List Int
vagasEscolas =
    [ 3, 3 ]


{-| Enzo e Fábio são do grupo cotista (grupo B). -}
grupoB : List Bool
grupoB =
    [ False, False, False, False, True, True ]


prefsAlunos : List (List Int)
prefsAlunos =
    [ [ 0, 1 ] -- Ana:   Bairro > Centro
    , [ 0, 1 ] -- Bia:   Bairro > Centro
    , [ 1, 0 ] -- Caio:  Centro > Bairro
    , [ 0, 1 ] -- Duda:  Bairro > Centro
    , [ 0, 1 ] -- Enzo:  Bairro > Centro (grupo B)
    , [ 1, 0 ] -- Fábio: Centro > Bairro (grupo B)
    ]


prioridadesEscolas : List (List Int)
prioridadesEscolas =
    [ [ 0, 1, 2, 3, 4, 5 ] -- Bairro: Ana > Bia > Caio > Duda > Enzo > Fábio
    , [ 5, 4, 3, 2, 1, 0 ] -- Centro: ordem inversa
    ]



-- FORMATAÇÃO ----------------------------------------------------------


nome : List String -> Int -> String
nome nomes i =
    E.emOu "?" i nomes


{-| "Ana: Suíte > Varanda > Mezanino > Fundos" -}
linhaPrefs : List String -> List String -> List (List Int) -> Int -> String
linhaPrefs nomes objetos prefs i =
    nome nomes i
        ++ ": "
        ++ String.join " > " (List.map (nome objetos) (E.emOu [] i prefs))


{-| "Ana–Fundos · Bia–Varanda · Caio–Suíte · Duda–Mezanino" -}
paresTexto : List String -> List String -> List Int -> String
paresTexto nomes objetos parceiro =
    parceiro
        |> List.indexedMap (\i j -> nome nomes i ++ "–" ++ nome objetos j)
        |> String.join " · "


ranksTexto : List Int -> String
ranksTexto ranks =
    String.join "," (List.map String.fromInt ranks)


{-| Float com vírgula decimal e casas fixas: fmt 2 9.139 = "9,14". -}
fmt : Int -> Float -> String
fmt casas valor =
    let
        fator =
            10 ^ casas

        total =
            round (valor * toFloat fator)

        inteiro =
            total // fator

        fracao =
            modBy fator total

        fracaoTexto =
            String.padLeft casas '0' (String.fromInt fracao)
    in
    if casas == 0 then
        String.fromInt inteiro

    else
        String.fromInt inteiro ++ "," ++ fracaoTexto


{-| Coordenada de SVG: ponto decimal, 1 casa. -}
coord : Float -> String
coord valor =
    let
        total =
            round (valor * 10)
    in
    String.fromInt (total // 10) ++ "." ++ String.fromInt (modBy 10 total)


{-| Percentual com 2 casas e vírgula: pct 864 46656 = "1,85%". -}
pct : Int -> Int -> String
pct parte todo =
    fmt 2 (100 * toFloat parte / toFloat todo) ++ "%"



-- RESULTADOS PRINCIPAIS (calculados uma vez por execução) -------------


gsRepublica : E.ResultadoGS
gsRepublica =
    E.galeShapley prefsMoradores prefsQuartos


gsQuartosPropoem : E.ResultadoGS
gsQuartosPropoem =
    E.otimoReceptores prefsMoradores prefsQuartos


{-| Emparelhamento por ordem de chegada: cada morador, na ordem da
lista, pega o quarto favorito ainda livre.
-}
chegada : List Int
chegada =
    E.ditaduraSerial prefsMoradores [ 0, 1, 2, 3 ]


estaveisRepublica : List (List Int)
estaveisRepublica =
    E.todosEstaveis prefsMoradores prefsQuartos


estaveisCiclico : List (List Int)
estaveisCiclico =
    E.todosEstaveis prefsCiclicoP prefsCiclicoR


ttcRepublica : E.ResultadoTTC
ttcRepublica =
    E.ttc prefsTTC donoTTC


residenciaResidentes : E.ResultadoMuitos
residenciaResidentes =
    E.gsMuitos prefsResidentes prefsHospitais vagasHospitais


residenciaHospitais : { atribuicao : List Int, propostas : Int }
residenciaHospitais =
    E.gsMuitosHospitais prefsResidentes prefsHospitais vagasHospitais


estaveisResidencia : List (List Int)
estaveisResidencia =
    E.todosEstaveisMuitos prefsResidentes prefsHospitais vagasHospitais


tamanhosEscala : List Int
tamanhosEscala =
    [ 10, 20, 30, 40, 50, 60, 80, 100 ]



-- DEMO ----------------------------------------------------------------


textoDemo : () -> String
textoDemo () =
    let
        bloqueantesChegada =
            E.paresBloqueantes prefsMoradores prefsQuartos chegada

        nomesBloqueantes =
            bloqueantesChegada
                |> List.map
                    (\( p, r ) ->
                        nome moradores p ++ "–" ++ nome quartos r
                    )
                |> String.join " e "

        escala100 =
            E.escala 100
    in
    String.join "\n"
        [ "ARA 375 — Emparelhamento estável e mercados de dois lados em Elm"
        , "Ninguém quer trocar de quarto"
        , ""
        , "[1] A república: 4 moradores, 4 quartos, listas de preferência"
        , "    " ++ linhaPrefs moradores quartos prefsMoradores 0
        , "    " ++ linhaPrefs moradores quartos prefsMoradores 1
        , "    " ++ linhaPrefs moradores quartos prefsMoradores 2
        , "    " ++ linhaPrefs moradores quartos prefsMoradores 3
        , "    Gale–Shapley (moradores propõem): "
            ++ String.fromInt gsRepublica.propostas
            ++ " propostas"
        , "    " ++ paresTexto moradores quartos gsRepublica.parceiro
        , "    ranks moradores "
            ++ ranksTexto (E.ranksProponentes prefsMoradores gsRepublica.parceiro)
            ++ " · quartos "
            ++ ranksTexto (E.ranksReceptores prefsQuartos gsRepublica.parceiro)
            ++ " — único emparelhamento estável"
        , "    (Ana fica com a última escolha: estável não é sinônimo de justo)"
        , ""
        , "[2] Por ordem de chegada seria "
            ++ paresTexto moradores quartos chegada
            ++ ","
        , "    mas "
            ++ nomesBloqueantes
            ++ " são pares bloqueantes:"
        , "    trocariam por conta própria e o arranjo desmancharia."
        , ""
        , "[3] No mercado cíclico 3×3 há "
            ++ String.fromInt (List.length estaveisCiclico)
            ++ " estáveis: ranks dos moradores"
        , "    (1,1,1), (2,2,2) e (3,3,3). Quem propõe escolhe o extremo."
        , ""
        , "[4] Mentir compensa? Para quem propõe, nunca: "
            ++ String.fromInt (E.violacoesProponente ())
            ++ " desvios"
        , "    lucrativos em todos os 46.656 mercados 3×3. Para quem recebe,"
        , "    às vezes: a Varanda reordena a lista e sobe de Ana (2ª)"
        , "    para Caio (1ª) — "
            ++ pct (E.perfisReceptorManipulavel ()) 46656
            ++ " dos mercados têm receptor manipulável."
        , ""
        , "[5] TTC (troca de quartos com dono): Ana→Suíte, Bia→Mezanino,"
        , "    Caio→Varanda formam um ciclo de três e todos ficam com a"
        , "    1ª escolha — sem nenhuma troca bilateral vantajosa."
        , "    Duda fica no Fundos. O resultado está no núcleo."
        , ""
        , "[6] Residência médica (vagas 2,2,2): residentes propõem e em "
            ++ String.fromInt residenciaResidentes.propostas
            ++ " propostas"
        , "    sai Central{Ana,Duda} Norte{Caio} Sul{Bia,Enzo}. Há "
            ++ String.fromInt (List.length estaveisResidencia)
            ++ " estáveis"
        , "    e o Norte preenche só 1 das 2 vagas em todos (hospitais rurais)."
        , ""
        , "[7] Cotas na escola do Bairro (3 vagas): sem cota, "
            ++ ocupacaoTexto (E.daCotas prefsAlunos prioridadesEscolas vagasEscolas [ 0, 0 ] grupoB).ocupacao
        , "    com 1 vaga reservada ao grupo B, "
            ++ ocupacaoTexto (E.daCotas prefsAlunos prioridadesEscolas vagasEscolas [ 1, 0 ] grupoB).ocupacao
            ++ "."
        , ""
        , "[8] Escala (média de 20 mercados aleatórios): n=100 → "
            ++ fmt 1 escala100.propostas
            ++ " propostas,"
        , "    rank médio "
            ++ fmt 2 escala100.rankProponentes
            ++ " para quem propõe contra "
            ++ fmt 2 escala100.rankReceptores
            ++ " para quem"
        , "    recebe. Propor é poder."
        , ""
        ]


{-| "{Ana,Bia,Duda}" da primeira escola, para a demo. -}
ocupacaoTexto : List (List Int) -> String
ocupacaoTexto ocupacao =
    "Bairro{"
        ++ String.join "," (List.map (nome alunos) (E.emOu [] 0 ocupacao))
        ++ "}"



-- COMANDOS ------------------------------------------------------------


eventoTexto : E.Evento -> String
eventoTexto evento =
    case evento of
        E.Aceita p r ->
            nome moradores p ++ " propõe à " ++ nome quartos r ++ " → segura (por enquanto)"

        E.Rejeita p r ->
            nome moradores p ++ " propõe à " ++ nome quartos r ++ " → rejeitada de cara"

        E.Desbanca p r atual ->
            nome moradores p
                ++ " propõe à "
                ++ nome quartos r
                ++ " → desbanca "
                ++ nome moradores atual


textoGS : () -> String
textoGS () =
    String.join "\n"
        ([ "Gale–Shapley na república (moradores propõem)"
         , ""
         , "Listas dos moradores:"
         ]
            ++ List.map (\i -> "  " ++ linhaPrefs moradores quartos prefsMoradores i) [ 0, 1, 2, 3 ]
            ++ [ ""
               , "Prioridades dos quartos:"
               ]
            ++ List.map (\i -> "  " ++ linhaPrefs quartos moradores prefsQuartos i) [ 0, 1, 2, 3 ]
            ++ [ ""
               , "A dança das propostas (aceitação diferida):"
               ]
            ++ List.indexedMap
                (\i evento ->
                    "  "
                        ++ String.padLeft 2 ' ' (String.fromInt (i + 1))
                        ++ ". "
                        ++ eventoTexto evento
                )
                gsRepublica.trilha
            ++ [ ""
               , "Resultado em "
                    ++ String.fromInt gsRepublica.propostas
                    ++ " propostas: "
                    ++ paresTexto moradores quartos gsRepublica.parceiro
               , "Ranks moradores "
                    ++ ranksTexto (E.ranksProponentes prefsMoradores gsRepublica.parceiro)
                    ++ " · quartos "
                    ++ ranksTexto (E.ranksReceptores prefsQuartos gsRepublica.parceiro)
               , "Pares bloqueantes: "
                    ++ String.fromInt
                        (List.length
                            (E.paresBloqueantes prefsMoradores prefsQuartos gsRepublica.parceiro)
                        )
                    ++ " (estável)"
               , ""
               , "Se os quartos propusessem, o resultado seria o mesmo ("
                    ++ paresTexto moradores quartos gsQuartosPropoem.parceiro
                    ++ "),"
               , "em apenas "
                    ++ String.fromInt gsQuartosPropoem.propostas
                    ++ " propostas: este mercado tem um único estável,"
               , "e ele é péssimo para a Ana (última escolha) e perfeito para os quartos."
               , "Estável quer dizer que ninguém consegue melhorar trocando —"
               , "não que o arranjo seja justo, nem que a Ana esteja feliz."
               , ""
               ]
        )


textoEstabilidade : () -> String
textoEstabilidade () =
    let
        identidade =
            [ 0, 1, 2, 3 ]

        descreve rotulo parceiro =
            let
                bloqueantes =
                    E.paresBloqueantes prefsMoradores prefsQuartos parceiro
            in
            [ rotulo ++ ": " ++ paresTexto moradores quartos parceiro
            , "  ranks moradores "
                ++ ranksTexto (E.ranksProponentes prefsMoradores parceiro)
                ++ " · quartos "
                ++ ranksTexto (E.ranksReceptores prefsQuartos parceiro)
            , "  pares bloqueantes: "
                ++ (if List.isEmpty bloqueantes then
                        "nenhum — estável"

                    else
                        bloqueantes
                            |> List.map
                                (\( p, r ) ->
                                    nome moradores p ++ "–" ++ nome quartos r
                                )
                            |> String.join ", "
                   )
            ]
    in
    String.join "\n"
        ([ "Estabilidade: quem quer trocar com quem?"
         , ""
         , "Um par bloqueante é um morador e um quarto que preferem um ao"
         , "outro em vez dos parceiros atuais. Se existe um, o arranjo"
         , "desmancha por conta própria. Estável = nenhum par bloqueante."
         , ""
         ]
            ++ descreve "Ordem de chegada" chegada
            ++ [ "  Duda ficou com o Fundos (4ª escolha) e a Varanda com o Caio"
               , "  (último da lista dela): os dois preferem ficar juntos. Idem"
               , "  Duda–Mezanino. A chegada é rápida, mas não se sustenta."
               , ""
               ]
            ++ descreve "Arranjo qualquer" identidade
            ++ [ "  Bia está na Varanda? Não: Bia–Fundos, e a Varanda prefere a"
               , "  Bia ao Caio. Um único par bloqueante já derruba o arranjo."
               , ""
               ]
            ++ descreve "Gale–Shapley" gsRepublica.parceiro
            ++ [ "  A Ana odeia o resultado (Fundos, 4ª escolha), mas todo quarto"
               , "  que ela prefere está com alguém que o quarto prefere a ela."
               , "  Não há troca que melhore os dois lados ao mesmo tempo."
               , ""
               , "Força bruta nas 24 permutações: "
                    ++ String.fromInt (List.length estaveisRepublica)
                    ++ " emparelhamento estável."
               , ""
               ]
        )


textoReticulado : () -> String
textoReticulado () =
    let
        trio =
            [ "Ana", "Bia", "Caio" ]

        trioQuartos =
            [ "Varanda", "Suíte", "Fundos" ]

        linhaEstavel parceiro =
            "  "
                ++ paresTexto trio trioQuartos parceiro
                ++ "   ranks moradores "
                ++ ranksTexto (E.ranksProponentes prefsCiclicoP parceiro)
                ++ " · quartos "
                ++ ranksTexto (E.ranksReceptores prefsCiclicoR parceiro)

        ordenados =
            List.sortBy
                (\parceiro -> List.sum (E.ranksProponentes prefsCiclicoP parceiro))
                estaveisCiclico
    in
    String.join "\n"
        ([ "O reticulado dos emparelhamentos estáveis (mercado cíclico 3×3)"
         , ""
         , "Moradores: Ana: Varanda > Suíte > Fundos · Bia: Suíte > Fundos > Varanda"
         , "           Caio: Fundos > Varanda > Suíte"
         , "Quartos:   Varanda: Bia > Caio > Ana · Suíte: Caio > Ana > Bia"
         , "           Fundos: Ana > Bia > Caio"
         , ""
         , "Força bruta nas 6 permutações acha "
            ++ String.fromInt (List.length estaveisCiclico)
            ++ " estáveis:"
         ]
            ++ List.map linhaEstavel ordenados
            ++ [ ""
               , "O de cima é o ótimo dos moradores (eles propõem e todos ficam"
               , "com a 1ª escolha; os quartos, com a última). O de baixo é o"
               , "ótimo dos quartos. O do meio é o compromisso perfeito: todo"
               , "mundo na 2ª escolha. Os estáveis formam um reticulado"
               , "(teorema de Conway): o encontro de dois estáveis — cada"
               , "morador com o melhor dos dois parceiros — também é estável,"
               , "e o mesmo vale para a junção (cada um com o pior)."
               , ""
               , "Na república 4×4 do comando `gs`, o reticulado tem um ponto só:"
               , "  " ++ paresTexto moradores quartos gsRepublica.parceiro
               , "Moradores propondo ou quartos propondo, cai no mesmo lugar —"
               , "e esse lugar é ótimo para os quartos. Quem propõe escolhe o"
               , "extremo do reticulado; quando o reticulado é um ponto, não há"
               , "extremo para escolher."
               , ""
               ]
        )


textoManipulacao : () -> String
textoManipulacao () =
    let
        trio =
            [ "Ana", "Bia", "Caio" ]

        trioQuartos =
            [ "Varanda", "Suíte", "Fundos" ]

        verdade =
            E.galeShapley prefsManipP prefsManipR

        prefsMentira =
            [ [ 2, 1, 0 ], [ 0, 2, 1 ], [ 0, 1, 2 ] ]

        mentira =
            E.galeShapley prefsManipP prefsMentira

        bostonVerdade =
            E.boston prefsBoston prioridadesBoston

        bostonMentira =
            E.boston [ [ 0, 1, 2 ], [ 0, 1, 2 ], [ 1, 0, 2 ] ] prioridadesBoston

        manipulaveis =
            E.perfisReceptorManipulavel ()

        daMentira =
            E.galeShapley
                [ [ 0, 1, 2 ], [ 0, 1, 2 ], [ 1, 0, 2 ] ]
                prioridadesBoston
    in
    String.join "\n"
        [ "Manipulação estratégica: vale mentir na lista?"
        , ""
        , "Quem propõe: nunca. Verificação exaustiva em todos os 46.656"
        , "mercados 3×3 (216 perfis de cada lado), com o proponente 0"
        , "testando as 5 listas falsas possíveis:"
        , "  desvios lucrativos do proponente: "
            ++ String.fromInt (E.violacoesProponente ())
        , "É o teorema de Dubins–Freedman/Roth: na aceitação diferida,"
        , "declarar a verdade é estratégia dominante para quem propõe."
        , ""
        , "Quem recebe: às vezes. Exemplo (moradores propõem):"
        , "  Ana: Varanda > Suíte > Fundos · Bia: idem · Caio: Suíte > Varanda > Fundos"
        , "  Varanda: Caio > Ana > Bia · Suíte: Ana > Caio > Bia · Fundos: Ana > Bia > Caio"
        , "  Verdade:  "
            ++ paresTexto trio trioQuartos verdade.parceiro
            ++ " ("
            ++ String.fromInt verdade.propostas
            ++ " propostas)"
        , "  A Varanda declara Caio > Bia > Ana (rebaixa a Ana):"
        , "  Mentira:  "
            ++ paresTexto trio trioQuartos mentira.parceiro
            ++ " ("
            ++ String.fromInt mentira.propostas
            ++ " propostas)"
        , "  A Varanda sobe da Ana (2ª escolha) para o Caio (1ª). Rejeitar"
        , "  quem você aceitaria pode atrair quem você prefere."
        , "  Mercados 3×3 com algum receptor manipulável: "
            ++ String.fromInt manipulaveis
            ++ " de 46.656 ("
            ++ pct manipulaveis 46656
            ++ ")."
        , "  Roth provou que não há saída: nenhum mecanismo estável é à"
        , "  prova de estratégia para os dois lados ao mesmo tempo."
        , ""
        , "E no mecanismo de Boston (aceitação imediata), quem se candidata"
        , "também manipula. Todos querem Azul > Verde > Rosa:"
        , "  Boston, verdade:  "
            ++ paresTexto trio escolasBoston bostonVerdade
        , "  Caio declara Verde > Azul > Rosa e fura a fila:"
        , "  Boston, mentira:  "
            ++ paresTexto trio escolasBoston bostonMentira
        , "  Aceitação diferida, mesma mentira: "
            ++ paresTexto trio escolasBoston daMentira.parceiro
            ++ " (não adiantou)."
        , ""
        ]


textoTTC : () -> String
textoTTC () =
    let
        bilaterais =
            E.trocasBilaterais prefsTTC donoTTC

        nucleo =
            E.nucleoOk prefsTTC donoTTC ttcRepublica.resultado
    in
    String.join "\n"
        ([ "TTC: troca de quartos com dono (top trading cycles)"
         , ""
         , "Cada morador já tem um quarto e aponta para o dono do favorito:"
         ]
            ++ List.map
                (\i ->
                    "  "
                        ++ linhaPrefs moradores quartos prefsTTC i
                        ++ "  (dono atual: "
                        ++ nome quartos (E.posicao i donoTTC)
                        ++ ")"
                )
                [ 0, 1, 2, 3 ]
            ++ [ ""
               , "Trocas bilaterais vantajosas a partir da dotação: "
                    ++ String.fromInt (List.length bilaterais)
               , "Nenhum par melhora trocando só entre si: a Ana quer a Suíte da"
               , "Bia, mas a Bia não quer a Varanda da Ana. Negociação par a par"
               , "trava aqui."
               , ""
               , "Rodada 1 do TTC: Ana→Bia (Suíte), Bia→Caio (Mezanino),"
               , "Caio→Ana (Varanda) formam um ciclo; Duda aponta para si mesma"
               , "(Fundos). Os ciclos se resolvem de uma vez:"
               , "  " ++ paresTexto moradores quartos ttcRepublica.resultado
               , "  ranks "
                    ++ ranksTexto (E.ranksProponentes prefsTTC ttcRepublica.resultado)
                    ++ " — todo mundo na 1ª escolha."
               , ""
               , "O resultado está no núcleo? "
                    ++ (if nucleo then
                            "Sim"
                        else
                            "Não"
                       )
                    ++ " (força bruta em todas as"
               , "coalizões e realocações dos quartos que elas possuem: nenhuma"
               , "coalizão consegue deixar todos pelo menos tão bem e alguém"
               , "melhor). O TTC acha o único resultado do núcleo e é à prova"
               , "de estratégia — é o mecanismo clássico de troca de casas"
               , "(Shapley–Scarf, 1974) e de alocação de órgãos para transplante."
               , ""
               ]
        )


textoCasas : () -> String
textoCasas () =
    let
        ordem =
            [ 2, 0, 1, 3 ]

        resultado =
            E.ditaduraSerial prefsSerial ordem

        -- todas as 24 ordens possíveis
        permutacoes4 =
            let
                insere x lista =
                    case lista of
                        [] ->
                            [ [ x ] ]

                        y :: resto ->
                            (x :: lista) :: List.map (\l -> y :: l) (insere x resto)

                perms lista =
                    case lista of
                        [] ->
                            [ [] ]

                        x :: resto ->
                            List.concatMap (insere x) (perms resto)
            in
            perms [ 0, 1, 2, 3 ]

        somas =
            List.map
                (\o ->
                    List.sum
                        (E.ranksProponentes prefsSerial
                            (E.ditaduraSerial prefsSerial o)
                        )
                )
                permutacoes4

        primeiraEscolha i =
            permutacoes4
                |> List.filter
                    (\o ->
                        E.emOu -1 i
                            (E.ranksProponentes prefsSerial
                                (E.ditaduraSerial prefsSerial o)
                            )
                            == 1
                    )
                |> List.length

        ultimaEscolha i =
            permutacoes4
                |> List.filter
                    (\o ->
                        E.emOu -1 i
                            (E.ranksProponentes prefsSerial
                                (E.ditaduraSerial prefsSerial o)
                            )
                            == 4
                    )
                |> List.length
    in
    String.join "\n"
        ([ "Alocação de casas sem dotação: ditadura serial"
         , ""
         , "Quartos vagos, ninguém é dono de nada. Na ordem do sorteio"
         , "(Caio, Ana, Bia, Duda), cada um pega o favorito ainda livre:"
         ]
            ++ List.map (\i -> "  " ++ linhaPrefs moradores quartos prefsSerial i) [ 0, 1, 2, 3 ]
            ++ [ ""
               , "  " ++ paresTexto moradores quartos resultado
               , "  ranks "
                    ++ ranksTexto (E.ranksProponentes prefsSerial resultado)
                    ++ " (soma "
                    ++ String.fromInt (List.sum (E.ranksProponentes prefsSerial resultado))
                    ++ ")"
               , ""
               , "A ditadura serial é eficiente de Pareto e à prova de estratégia"
               , "(não há o que declarar além da lista, e mentir só piora), mas a"
               , "ordem é o destino. Nas 24 ordens possíveis:"
               , "  soma dos ranks varia de "
                    ++ String.fromInt (Maybe.withDefault 0 (List.minimum somas))
                    ++ " a "
                    ++ String.fromInt (Maybe.withDefault 0 (List.maximum somas))
               , "  vezes na 1ª escolha: "
                    ++ String.join " · "
                        (List.map
                            (\i -> nome moradores i ++ " " ++ String.fromInt (primeiraEscolha i))
                            [ 0, 1, 2, 3 ]
                        )
               , "  vezes na última:     "
                    ++ String.join " · "
                        (List.map
                            (\i -> nome moradores i ++ " " ++ String.fromInt (ultimaEscolha i))
                            [ 0, 1, 2, 3 ]
                        )
               , "A Duda quer a Suíte, que quase ninguém disputa: mesmo por último"
               , "na fila ela costuma se dar bem. Já a Varanda é o quarto da briga."
               , ""
               , "Com dotação (cada um já tem um quarto), o mecanismo certo é o"
               , "TTC — rode `./bin/ara375 ttc`. Com prioridades das escolas, é a"
               , "aceitação diferida — e o Boston, manipulável, fica de exemplo"
               , "do que não fazer (`./bin/ara375 manipulacao`)."
               , ""
               ]
        )


ocupacaoHospitalTexto : List Int -> String
ocupacaoHospitalTexto atribuicao =
    hospitais
        |> List.indexedMap
            (\h hospital ->
                hospital
                    ++ "{"
                    ++ String.join ","
                        (List.filterMap
                            (\r ->
                                if E.emOu -1 r atribuicao == h then
                                    Just (nome residentes r)

                                else
                                    Nothing
                            )
                            [ 0, 1, 2, 3, 4 ]
                        )
                    ++ "}"
            )
        |> String.join " "


textoResidencia : () -> String
textoResidencia () =
    let
        contagens =
            List.map
                (\atribuicao ->
                    List.map
                        (\h ->
                            List.length (List.filter (\x -> x == h) atribuicao)
                        )
                        [ 0, 1, 2 ]
                )
                estaveisResidencia
    in
    String.join "\n"
        ([ "Residência médica: muitos-para-um (vagas Central 2, Norte 2, Sul 2)"
         , ""
         , "Residentes:"
         ]
            ++ List.map (\i -> "  " ++ linhaPrefs residentes hospitais prefsResidentes i) [ 0, 1, 2, 3, 4 ]
            ++ [ "Hospitais:" ]
            ++ List.map (\i -> "  " ++ linhaPrefs hospitais residentes prefsHospitais i) [ 0, 1, 2 ]
            ++ [ ""
               , "Residentes propondo (aceitação diferida, como no NRMP):"
               , "  "
                    ++ ocupacaoHospitalTexto residenciaResidentes.atribuicao
                    ++ " em "
                    ++ String.fromInt residenciaResidentes.propostas
                    ++ " propostas"
               , "  ranks dos residentes "
                    ++ ranksTexto
                        (E.ranksProponentes prefsResidentes residenciaResidentes.atribuicao)
               , ""
               , "Hospitais propondo:"
               , "  "
                    ++ ocupacaoHospitalTexto residenciaHospitais.atribuicao
                    ++ " em "
                    ++ String.fromInt residenciaHospitais.propostas
                    ++ " propostas"
               , "  ranks dos residentes "
                    ++ ranksTexto
                        (E.ranksProponentes prefsResidentes residenciaHospitais.atribuicao)
               , ""
               , "Força bruta: "
                    ++ String.fromInt (List.length estaveisResidencia)
                    ++ " emparelhamentos estáveis:"
               ]
            ++ List.map
                (\atribuicao -> "  " ++ ocupacaoHospitalTexto atribuicao)
                estaveisResidencia
            ++ [ ""
               , "Repare no Norte: preenche "
                    ++ String.fromInt (E.emOu 0 1 (E.emOu [] 0 contagens))
                    ++ " das 2 vagas em todos os estáveis."
               , "É o teorema dos hospitais rurais: em todo emparelhamento"
               , "estável, cada hospital preenche o mesmo número de vagas e o"
               , "conjunto de residentes alocados é o mesmo. Hospital que não"
               , "lota num estável não lota em nenhum — não adianta trocar o"
               , "algoritmo, o problema é a demanda."
               , ""
               , "Detalhe histórico: até 1997 o NRMP americano rodava com os"
               , "hospitais propondo; a reforma de Roth–Peranson virou o sentido"
               , "para os residentes proporem (e passou a tratar casais, que"
               , "quebram a existência de estável — ver ressalvas no README)."
               , ""
               ]
        )


textoCotas : () -> String
textoCotas () =
    let
        resultado cota =
            E.daCotas prefsAlunos prioridadesEscolas vagasEscolas [ cota, 0 ] grupoB

        linha cota =
            let
                r =
                    resultado cota

                escola e =
                    nome escolasCotas e
                        ++ "{"
                        ++ String.join ","
                            (List.map (nome alunos) (E.emOu [] e r.ocupacao))
                        ++ "}"
            in
            "  cota "
                ++ String.fromInt cota
                ++ ": "
                ++ escola 0
                ++ " "
                ++ escola 1
    in
    String.join "\n"
        ([ "Cotas: aceitação diferida com reserva de vagas"
         , ""
         , "Duas escolas com 3 vagas. Enzo e Fábio são do grupo cotista (B)."
         , "Prioridade do Bairro: Ana > Bia > Caio > Duda > Enzo > Fábio."
         , "Prioridade do Centro: a ordem inversa. Preferências:"
         ]
            ++ List.map
                (\i ->
                    "  "
                        ++ linhaPrefs alunos escolasCotas prefsAlunos i
                        ++ (if E.emOu False i grupoB then
                                "  (grupo B)"

                            else
                                ""
                           )
                )
                [ 0, 1, 2, 3, 4, 5 ]
            ++ [ ""
               , "A função de escolha do Bairro reserva `cota` vagas: primeiro"
               , "entram os melhores cotistas, depois o resto por prioridade."
               , ""
               , linha 0
               , linha 1
               , linha 2
               , ""
               , "Sem cota, o Enzo (5º na prioridade) fica fora do Bairro. Com"
               , "1 vaga reservada, ele entra e quem cai para o Centro é a Duda"
               , "(4ª na prioridade, última entre os não cotistas que entravam)."
               , "A cota 2 não muda nada aqui: o Fábio prefere o Centro e nem"
               , "se candidata ao Bairro em primeiro lugar — reserva sem demanda"
               , "é só papel. A aceitação diferida com essa função de escolha"
               , "continua à prova de estratégia para os alunos (Hafalir–Yenmez–"
               , "Yildirim), desde que a escolha seja substitutável, como esta."
               , ""
               ]
        )


textoEscala : () -> String
textoEscala () =
    let
        linha n =
            let
                e =
                    E.escala n
            in
            "  n="
                ++ String.padLeft 3 ' ' (String.fromInt n)
                ++ "  propostas "
                ++ String.padLeft 7 ' ' (fmt 1 e.propostas)
                ++ "  rank quem propõe "
                ++ fmt 2 e.rankProponentes
                ++ "  rank quem recebe "
                ++ fmt 2 e.rankReceptores
    in
    String.join "\n"
        ([ "Escala: mercados aleatórios (média de 20, sementes 375..394)"
         , ""
         ]
            ++ List.map linha tamanhosEscala
            ++ [ ""
               , "Quem propõe fica com rank médio crescendo devagar (perto de"
               , "ln n); quem recebe piora rápido. Com n=100, quem propõe fica"
               , "em média com a "
                    ++ fmt 2 (E.escala 100).rankProponentes
                    ++ "ª escolha e quem recebe com a "
                    ++ fmt 2 (E.escala 100).rankReceptores
                    ++ "ª."
               , "O número de propostas também é modesto: bem abaixo do teto"
               , "n² = 10.000. É por isso que a escolha de quem propõe é a"
               , "decisão política central do desenho de mercado: no NRMP,"
               , "residentes; no namoro à moda antiga de Gale–Shapley, tanto faz"
               , "para a existência — mas não para quem sai ganhando."
               , ""
               ]
        )



-- GRÁFICO -------------------------------------------------------------


textoGrafico : () -> String
textoGrafico () =
    let
        pontos =
            List.map (\n -> ( n, E.escala n )) tamanhosEscala

        escalaDe pts n =
            pts
                |> List.filter (\( m, _ ) -> m == n)
                |> List.head
                |> Maybe.map Tuple.second
                |> Maybe.withDefault
                    { propostas = 0, rankProponentes = 0, rankReceptores = 0 }

        xDe n =
            120 + toFloat (n - 10) / 90 * 600

        yDe rankMedio =
            384 - rankMedio / 15 * 300

        linhaPontos seletor =
            pontos
                |> List.map
                    (\( n, e ) ->
                        coord (xDe n) ++ "," ++ coord (yDe (seletor e))
                    )
                |> String.join " "

        circulos seletor cor =
            pontos
                |> List.map
                    (\( n, e ) ->
                        "<circle cx=\""
                            ++ coord (xDe n)
                            ++ "\" cy=\""
                            ++ coord (yDe (seletor e))
                            ++ "\" r=\"4\" fill=\""
                            ++ cor
                            ++ "\"/>"
                    )
                |> String.join "\n  "

        rotulosX =
            pontos
                |> List.map
                    (\( n, _ ) ->
                        "<text x=\""
                            ++ coord (xDe n)
                            ++ "\" y=\"408\" text-anchor=\"middle\" font-family=\"Courier New, monospace\" font-size=\"14\" fill=\"#4a4238\">"
                            ++ String.fromInt n
                            ++ "</text>"
                    )
                |> String.join "\n  "

        gradesY =
            [ 0, 5, 10, 15 ]
                |> List.map
                    (\v ->
                        "<line x1=\"120\" y1=\""
                            ++ coord (yDe (toFloat v))
                            ++ "\" x2=\"720\" y2=\""
                            ++ coord (yDe (toFloat v))
                            ++ "\" stroke=\"#d8cdb4\" stroke-width=\"1\"/>"
                            ++ "<text x=\"108\" y=\""
                            ++ coord (yDe (toFloat v) + 5)
                            ++ "\" text-anchor=\"end\" font-family=\"Courier New, monospace\" font-size=\"14\" fill=\"#4a4238\">"
                            ++ String.fromInt v
                            ++ "</text>"
                    )
                |> String.join "\n  "
    in
    String.join "\n"
        [ "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"820\" height=\"460\" viewBox=\"0 0 820 460\">"
        , "<rect x=\"0\" y=\"0\" width=\"820\" height=\"460\" fill=\"#b98a5a\"/>"
        , "<g fill=\"#a87a4e\">"
        , "  <circle cx=\"40\" cy=\"60\" r=\"3\"/><circle cx=\"780\" cy=\"40\" r=\"2\"/><circle cx=\"60\" cy=\"420\" r=\"2\"/><circle cx=\"790\" cy=\"430\" r=\"3\"/><circle cx=\"400\" cy=\"24\" r=\"2\"/><circle cx=\"24\" cy=\"230\" r=\"2\"/><circle cx=\"796\" cy=\"240\" r=\"2\"/>"
        , "</g>"
        , "<g transform=\"rotate(-0.6 410 230)\">"
        , "<rect x=\"58\" y=\"34\" width=\"704\" height=\"392\" fill=\"#fdf6e0\" stroke=\"#d8cdb4\"/>"
        , "<text x=\"120\" y=\"70\" font-family=\"Georgia, serif\" font-size=\"21\" fill=\"#33302a\">Rank médio por tamanho do mercado (quem propõe ganha)</text>"
        , "  " ++ gradesY
        , "<line x1=\"120\" y1=\"84\" x2=\"120\" y2=\"384\" stroke=\"#8a7d63\" stroke-width=\"2\"/>"
        , "<line x1=\"120\" y1=\"384\" x2=\"720\" y2=\"384\" stroke=\"#8a7d63\" stroke-width=\"2\"/>"
        , "<polyline points=\"" ++ linhaPontos .rankReceptores ++ "\" fill=\"none\" stroke=\"#b03a2e\" stroke-width=\"3\"/>"
        , "<polyline points=\"" ++ linhaPontos .rankProponentes ++ "\" fill=\"none\" stroke=\"#2456a6\" stroke-width=\"3\"/>"
        , "  " ++ circulos .rankReceptores "#b03a2e"
        , "  " ++ circulos .rankProponentes "#2456a6"
        , "  " ++ rotulosX
        , "<text x=\"420\" y=\"438\" text-anchor=\"middle\" font-family=\"Courier New, monospace\" font-size=\"14\" fill=\"#4a4238\">n (moradores = quartos) · média de 20 mercados aleatórios</text>"
        , "<g font-family=\"Courier New, monospace\" font-size=\"15\">"
        , "<line x1=\"150\" y1=\"104\" x2=\"186\" y2=\"104\" stroke=\"#2456a6\" stroke-width=\"3\"/>"
        , "<text x=\"194\" y=\"109\" fill=\"#33302a\">quem propõe (n=100: " ++ fmt 2 (E.escala 100).rankProponentes ++ ")</text>"
        , "<line x1=\"150\" y1=\"130\" x2=\"186\" y2=\"130\" stroke=\"#b03a2e\" stroke-width=\"3\"/>"
        , "<text x=\"194\" y=\"135\" fill=\"#33302a\">quem recebe (n=100: " ++ fmt 2 (E.escala 100).rankReceptores ++ ")</text>"
        , "</g>"
        , "</g>"
        , "<circle cx=\"86\" cy=\"52\" r=\"9\" fill=\"#c0392b\" stroke=\"#922b21\" stroke-width=\"2\"/>"
        , "<circle cx=\"734\" cy=\"48\" r=\"9\" fill=\"#2471a3\" stroke=\"#1a5276\" stroke-width=\"2\"/>"
        , "</svg>"
        , ""
        ]



-- PÁGINA (quadro de avisos da república) ------------------------------


textoPagina : () -> String
textoPagina () =
    let
        bilhetePrefs =
            List.map
                (\i ->
                    "<li>" ++ linhaPrefs moradores quartos prefsMoradores i ++ "</li>"
                )
                [ 0, 1, 2, 3 ]
                |> String.join "\n        "

        resultado =
            paresTexto moradores quartos gsRepublica.parceiro

        escala100 =
            E.escala 100
    in
    String.join "\n"
        [ "<!DOCTYPE html>"
        , "<html lang=\"pt-BR\">"
        , "<head>"
        , "<meta charset=\"utf-8\">"
        , "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">"
        , "<title>ARA 375 — quadro de avisos da república</title>"
        , "<style>"
        , "body { margin:0; padding:28px 16px 40px; background:#b98a5a;"
        , "  background-image: radial-gradient(#a87a4e 1.2px, transparent 1.3px),"
        , "    radial-gradient(#c79a68 1px, transparent 1.1px);"
        , "  background-size: 26px 26px, 18px 18px; background-position: 0 0, 9px 11px;"
        , "  font-family: Georgia, 'Times New Roman', serif; color:#33302a; }"
        , "main { max-width: 880px; margin: 0 auto; }"
        , ".bilhete { position:relative; background:#fdf6e0; padding:20px 24px 18px;"
        , "  margin: 0 0 26px; box-shadow: 2px 3px 8px rgba(60,40,20,.35); }"
        , ".bilhete::before { content:''; position:absolute; top:-9px; left:50%;"
        , "  width:18px; height:18px; margin-left:-9px; border-radius:50%;"
        , "  background:#c0392b; border:2px solid #922b21;"
        , "  box-shadow: inset -2px -3px 4px rgba(0,0,0,.25); }"
        , ".azul::before { background:#2471a3; border-color:#1a5276; }"
        , ".verde::before { background:#229954; border-color:#196f3d; }"
        , ".amarelo { background:#fef3a0; }"
        , ".rosa { background:#fde3e0; }"
        , ".pautado { background-image: repeating-linear-gradient(#fdf6e0 0 27px, #d8cdb4 27px 28px); }"
        , ".torto-esq { transform: rotate(-1.1deg); }"
        , ".torto-dir { transform: rotate(0.9deg); }"
        , "h1 { margin:4px 0 2px; font-size:34px; letter-spacing:2px; }"
        , "h2 { margin:2px 0 10px; font-size:20px; }"
        , ".slogan { font-style:italic; font-size:19px; margin:0 0 8px; }"
        , "ul { margin:6px 0; padding-left:20px; line-height:1.55; }"
        , "p { line-height:1.55; margin:8px 0; }"
        , ".resultado { font-family:'Courier New', monospace; font-size:16px;"
        , "  background:rgba(255,255,255,.55); padding:10px 12px; border:1px dashed #8a7d63; }"
        , ".caneta { color:#2456a6; }"
        , ".marcador { color:#b03a2e; font-weight:bold; }"
        , "a { color:#2456a6; }"
        , "label { font-family:'Courier New', monospace; font-size:14px; }"
        , "select, button { font-family:'Courier New', monospace; font-size:14px;"
        , "  padding:4px 8px; background:#fffdf4; border:1px solid #8a7d63; }"
        , "button { cursor:pointer; }"
        , ".grade { display:grid; grid-template-columns:1fr 1fr; gap:26px; }"
        , "@media (max-width:640px) { .grade { grid-template-columns:1fr; } }"
        , "footer { text-align:center; color:#5d4630; font-family:'Courier New', monospace; font-size:13px; }"
        , "</style>"
        , "</head>"
        , "<body>"
        , "<main>"
        , "<section class=\"bilhete pautado torto-esq\">"
        , "  <h1>ARA 375</h1>"
        , "  <p class=\"slogan\">Ninguém quer trocar de quarto</p>"
        , "  <p>Emparelhamento estável e mercados de dois lados em <strong>Elm</strong>."
        , "  Gale–Shapley, pares bloqueantes, reticulado, TTC, residência médica"
        , "  e cotas — tudo calculado pelo núcleo Elm, sem JavaScript de enfeite.</p>"
        , "</section>"
        , "<div class=\"grade\">"
        , "<section class=\"bilhete azul torto-dir\">"
        , "  <h2>Listas dos moradores</h2>"
        , "  <ul>"
        , "        " ++ bilhetePrefs
        , "  </ul>"
        , "  <p class=\"caneta\">Gale–Shapley (moradores propõem), "
            ++ String.fromInt gsRepublica.propostas
            ++ " propostas:</p>"
        , "  <p class=\"resultado\">" ++ resultado ++ "</p>"
        , "  <p>Ranks moradores "
            ++ ranksTexto (E.ranksProponentes prefsMoradores gsRepublica.parceiro)
            ++ " · quartos "
            ++ ranksTexto (E.ranksReceptores prefsQuartos gsRepublica.parceiro)
            ++ ". Único estável — e a Ana fica com a última escolha.</p>"
        , "</section>"
        , "<section class=\"bilhete amarelo verde torto-esq\">"
        , "  <h2>Recados</h2>"
        , "  <ul>"
        , "    <li>Ordem de chegada <span class=\"marcador\">não se sustenta</span>:"
        , "      Duda–Varanda e Duda–Mezanino são pares bloqueantes.</li>"
        , "    <li>Mentir na lista: quem propõe nunca ganha (0 desvios em"
        , "      46.656 mercados 3×3); quem recebe, às vezes ("
            ++ pct (E.perfisReceptorManipulavel ()) 46656
            ++ ").</li>"
        , "    <li>TTC: ciclo Ana→Bia→Caio, todo mundo na 1ª escolha.</li>"
        , "    <li>Residência: o Norte preenche só 1 de 2 vagas em todos os"
        , "      estáveis (hospitais rurais).</li>"
        , "    <li>Escala n=100: rank médio "
            ++ fmt 2 escala100.rankProponentes
            ++ " (propõe) × "
            ++ fmt 2 escala100.rankReceptores
            ++ " (recebe).</li>"
        , "  </ul>"
        , "</section>"
        , "</div>"
        , "<section class=\"bilhete rosa torto-dir\">"
        , "  <h2>Consultar a API</h2>"
        , "  <form method=\"get\" action=\"/api/gs\">"
        , "    <label>quem propõe:"
        , "      <select name=\"lado\">"
        , "        <option value=\"moradores\">moradores</option>"
        , "        <option value=\"quartos\">quartos</option>"
        , "      </select>"
        , "    </label>"
        , "    <button type=\"submit\">rodar Gale–Shapley</button>"
        , "  </form>"
        , "  <form method=\"get\" action=\"/api/cotas\" style=\"margin-top:10px\">"
        , "    <label>cota no Bairro:"
        , "      <select name=\"cota\">"
        , "        <option value=\"0\">0</option>"
        , "        <option value=\"1\" selected>1</option>"
        , "        <option value=\"2\">2</option>"
        , "      </select>"
        , "    </label>"
        , "    <button type=\"submit\">alocar alunos</button>"
        , "  </form>"
        , "  <p><a href=\"/api/resumo\">/api/resumo</a> ·"
        , "     <a href=\"/api/reticulado\">/api/reticulado</a> ·"
        , "     <a href=\"/api/manipulacao\">/api/manipulacao</a> ·"
        , "     <a href=\"/api/ttc\">/api/ttc</a> ·"
        , "     <a href=\"/api/residencia\">/api/residencia</a> ·"
        , "     <a href=\"/api/escala\">/api/escala</a></p>"
        , "</section>"
        , "<footer>ARA 375 · Elm · quadro de avisos da república · só 127.0.0.1:3750</footer>"
        , "</main>"
        , "</body>"
        , "</html>"
        , ""
        ]



-- API JSON ------------------------------------------------------------


jsonOk : Enc.Value -> Resposta
jsonOk valor =
    ok (Enc.encode 0 valor ++ "\n")


jsonErro : Int -> String -> Resposta
jsonErro codigo mensagem =
    { texto = Enc.encode 0 (Enc.object [ ( "erro", Enc.string mensagem ) ]) ++ "\n"
    , codigo = codigo
    , erro = False
    }


paresJson : List String -> List String -> List Int -> Enc.Value
paresJson nomes objetos parceiro =
    Enc.list
        (\( i, j ) ->
            Enc.object
                [ ( "proponente", Enc.string (nome nomes i) )
                , ( "parceiro", Enc.string (nome objetos j) )
                ]
        )
        (List.indexedMap Tuple.pair parceiro)


despachaApi : List String -> Resposta
despachaApi args =
    case args of
        [ "resumo" ] ->
            jsonOk
                (Enc.object
                    [ ( "projeto", Enc.string "ARA 375" )
                    , ( "slogan", Enc.string "Ninguém quer trocar de quarto" )
                    , ( "linguagem", Enc.string "Elm" )
                    , ( "gsRepublica"
                      , Enc.object
                            [ ( "pares", paresJson moradores quartos gsRepublica.parceiro )
                            , ( "propostas", Enc.int gsRepublica.propostas )
                            , ( "ranksMoradores"
                              , Enc.list Enc.int
                                    (E.ranksProponentes prefsMoradores gsRepublica.parceiro)
                              )
                            , ( "ranksQuartos"
                              , Enc.list Enc.int
                                    (E.ranksReceptores prefsQuartos gsRepublica.parceiro)
                              )
                            , ( "estaveis", Enc.int (List.length estaveisRepublica) )
                            ]
                      )
                    , ( "estaveisCiclico", Enc.int (List.length estaveisCiclico) )
                    , ( "violacoesProponente", Enc.int (E.violacoesProponente ()) )
                    , ( "mercados3x3", Enc.int 46656 )
                    , ( "perfisReceptorManipulavel"
                      , Enc.int (E.perfisReceptorManipulavel ())
                      )
                    , ( "estaveisResidencia", Enc.int (List.length estaveisResidencia) )
                    ]
                )

        [ "gs", lado ] ->
            if lado == "moradores" then
                jsonOk (gsJson "moradores" gsRepublica)

            else if lado == "quartos" then
                jsonOk (gsJson "quartos" gsQuartosPropoem)

            else
                jsonErro 2 "parâmetro lado deve ser moradores ou quartos"

        [ "reticulado" ] ->
            jsonOk
                (Enc.object
                    [ ( "mercado", Enc.string "cíclico 3x3" )
                    , ( "estaveis"
                      , Enc.list
                            (\parceiro ->
                                Enc.object
                                    [ ( "pares"
                                      , paresJson [ "Ana", "Bia", "Caio" ]
                                            [ "Varanda", "Suíte", "Fundos" ]
                                            parceiro
                                      )
                                    , ( "ranksMoradores"
                                      , Enc.list Enc.int
                                            (E.ranksProponentes prefsCiclicoP parceiro)
                                      )
                                    , ( "ranksQuartos"
                                      , Enc.list Enc.int
                                            (E.ranksReceptores prefsCiclicoR parceiro)
                                      )
                                    ]
                            )
                            estaveisCiclico
                      )
                    , ( "estaveisRepublica4x4", Enc.int (List.length estaveisRepublica) )
                    ]
                )

        [ "manipulacao" ] ->
            jsonOk
                (Enc.object
                    [ ( "mercados3x3", Enc.int 46656 )
                    , ( "violacoesProponente", Enc.int (E.violacoesProponente ()) )
                    , ( "perfisReceptorManipulavel"
                      , Enc.int (E.perfisReceptorManipulavel ())
                      )
                    , ( "percentualReceptorManipulavel"
                      , Enc.float
                            (100
                                * toFloat (E.perfisReceptorManipulavel ())
                                / 46656
                            )
                      )
                    ]
                )

        [ "ttc" ] ->
            jsonOk
                (Enc.object
                    [ ( "pares", paresJson moradores quartos ttcRepublica.resultado )
                    , ( "ranks"
                      , Enc.list Enc.int
                            (E.ranksProponentes prefsTTC ttcRepublica.resultado)
                      )
                    , ( "trocasBilaterais"
                      , Enc.int (List.length (E.trocasBilaterais prefsTTC donoTTC))
                      )
                    , ( "nucleo"
                      , Enc.bool (E.nucleoOk prefsTTC donoTTC ttcRepublica.resultado)
                      )
                    ]
                )

        [ "residencia" ] ->
            jsonOk
                (Enc.object
                    [ ( "vagas", Enc.list Enc.int vagasHospitais )
                    , ( "residentesPropoem"
                      , Enc.object
                            [ ( "atribuicao"
                              , paresJson residentes hospitais
                                    residenciaResidentes.atribuicao
                              )
                            , ( "propostas", Enc.int residenciaResidentes.propostas )
                            ]
                      )
                    , ( "hospitaisPropoem"
                      , Enc.object
                            [ ( "atribuicao"
                              , paresJson residentes hospitais
                                    residenciaHospitais.atribuicao
                              )
                            , ( "propostas", Enc.int residenciaHospitais.propostas )
                            ]
                      )
                    , ( "estaveis", Enc.int (List.length estaveisResidencia) )
                    , ( "ocupacaoEmTodosOsEstaveis"
                      , Enc.list
                            (\atribuicao ->
                                Enc.list Enc.int
                                    (List.map
                                        (\h ->
                                            List.length
                                                (List.filter (\x -> x == h) atribuicao)
                                        )
                                        [ 0, 1, 2 ]
                                    )
                            )
                            estaveisResidencia
                      )
                    ]
                )

        [ "cotas", cotaTexto ] ->
            case String.toInt cotaTexto of
                Just cota ->
                    if cota >= 0 && cota <= 2 then
                        let
                            r =
                                E.daCotas prefsAlunos
                                    prioridadesEscolas
                                    vagasEscolas
                                    [ cota, 0 ]
                                    grupoB
                        in
                        jsonOk
                            (Enc.object
                                [ ( "cotaBairro", Enc.int cota )
                                , ( "atribuicao", paresJson alunos escolasCotas r.atribuicao )
                                , ( "ocupacao"
                                  , Enc.list
                                        (\escola ->
                                            Enc.object
                                                [ ( "escola", Enc.string (nome escolasCotas escola) )
                                                , ( "alunos"
                                                  , Enc.list Enc.string
                                                        (List.map (nome alunos)
                                                            (E.emOu [] escola r.ocupacao)
                                                        )
                                                  )
                                                ]
                                        )
                                        [ 0, 1 ]
                                  )
                                ]
                            )

                    else
                        jsonErro 2 "parâmetro cota deve ser 0, 1 ou 2"

                Nothing ->
                    jsonErro 2 "parâmetro cota deve ser 0, 1 ou 2"

        [ "escala" ] ->
            jsonOk
                (Enc.object
                    [ ( "mercadosPorTamanho", Enc.int 20 )
                    , ( "sementes", Enc.string "375..394" )
                    , ( "tamanhos"
                      , Enc.list
                            (\n ->
                                let
                                    e =
                                        E.escala n
                                in
                                Enc.object
                                    [ ( "n", Enc.int n )
                                    , ( "propostasMedia", Enc.float e.propostas )
                                    , ( "rankProponentes", Enc.float e.rankProponentes )
                                    , ( "rankReceptores", Enc.float e.rankReceptores )
                                    ]
                            )
                            tamanhosEscala
                      )
                    ]
                )

        nomeApi :: _ ->
            jsonErro 3 ("rota de API desconhecida: " ++ nomeApi)

        [] ->
            jsonErro 3 "rota de API desconhecida"



gsJson : String -> E.ResultadoGS -> Enc.Value
gsJson lado resultado =
    Enc.object
        [ ( "quemPropoe", Enc.string lado )
        , ( "pares", paresJson moradores quartos resultado.parceiro )
        , ( "propostas", Enc.int resultado.propostas )
        , ( "ranksMoradores"
          , Enc.list Enc.int (E.ranksProponentes prefsMoradores resultado.parceiro)
          )
        , ( "ranksQuartos"
          , Enc.list Enc.int (E.ranksReceptores prefsQuartos resultado.parceiro)
          )
        , ( "paresBloqueantes"
          , Enc.int
                (List.length
                    (E.paresBloqueantes prefsMoradores prefsQuartos resultado.parceiro)
                )
          )
        ]



-- AJUDA ---------------------------------------------------------------


textoAjuda : () -> String
textoAjuda () =
    String.join "\n"
        [ "ARA 375 — Emparelhamento estável e mercados de dois lados em Elm"
        , "Ninguém quer trocar de quarto"
        , ""
        , "Uso: ./bin/ara375 <comando>"
        , ""
        , "  demo            passeio pelos resultados principais"
        , "  gs              Gale–Shapley na república, proposta a proposta"
        , "  estabilidade    pares bloqueantes: chegada × Gale–Shapley"
        , "  reticulado      todos os estáveis do mercado cíclico 3×3"
        , "  manipulacao     mentir na lista compensa? (exaustivo 3×3 + Boston)"
        , "  ttc             troca de quartos com dono (top trading cycles)"
        , "  casas           ditadura serial e o peso da ordem do sorteio"
        , "  residencia      residência médica muitos-para-um, hospitais rurais"
        , "  cotas           aceitação diferida com reserva de vagas"
        , "  escala          mercados aleatórios até n=100 (quem propõe ganha)"
        , "  grafico         SVG do rank médio por tamanho do mercado (stdout)"
        , "  pagina          HTML do quadro de avisos (stdout)"
        , "  api <nome> [parâmetro]"
        , "                  JSON: resumo, gs moradores|quartos, reticulado,"
        , "                  manipulacao, ttc, residencia, cotas 0|1|2, escala"
        , "  ajuda           esta ajuda"
        , "  --version       ARA 375 1.0.0"
        , ""
        , "Web: make serve  →  http://127.0.0.1:3750/ (só localhost)"
        , "O núcleo é Elm compilado para JavaScript e executado com Node"
        , "(Platform.worker headless; ver README)."
        , ""
        ]
