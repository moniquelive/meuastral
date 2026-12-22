module BiorhythmView exposing (content)

import Chart as C
import Chart.Attributes as CA
import Html as H exposing (Html, div)
import Html.Attributes as HA exposing (class)
import Locale
import Round as R


content : Locale.Locale -> Int -> Html msg
content locale ageInDays =
    let
        localizedCopy =
            Locale.copy locale
    in
    div []
        [ H.p [ class "meuastral-cycle-hint" ] [ H.text localizedCopy.cycleChartHint ]
        , H.p [ class "meuastral-cycle-hint" ] [ H.text localizedCopy.cycleScaleHint ]
        , div [ class "meuastral-cycles" ]
            [ bioCard locale 23 "var(--ma-cycle-physical)" localizedCopy.biorhythmPhysical localizedCopy.biorhythmPhysicalTooltip ageInDays
            , bioCard locale 28 "var(--ma-cycle-emotional)" localizedCopy.biorhythmEmotional localizedCopy.biorhythmEmotionalTooltip ageInDays
            , bioCard locale 33 "var(--ma-cycle-intellectual)" localizedCopy.biorhythmIntellectual localizedCopy.biorhythmIntellectualTooltip ageInDays
            ]
        ]


bioCard : Locale.Locale -> Float -> String -> String -> String -> Int -> Html msg
bioCard locale period color label tooltip ageInDays =
    let
        localizedCopy =
            Locale.copy locale

        percentage value =
            if Locale.toQueryParam locale == "pt-BR" then
                String.replace "." "," value ++ "%"

            else
                value ++ "%"

        valueToday =
            bioValue period ageInDays

        today =
            percentage valueToday

        summary =
            label ++ ". " ++ localizedCopy.cycleStart ++ percentage (bioValue period (ageInDays - interval)) ++ ". " ++ localizedCopy.cycleToday ++ today ++ "."

        position =
            if valueToday == "0" || valueToday == "0.00" then
                localizedCopy.cycleMiddle

            else if String.startsWith "-" today then
                localizedCopy.cycleBelow

            else
                localizedCopy.cycleAbove
    in
    H.article [ class "card meuastral-cycle" ]
        [ div [ class "meuastral-cycle__heading" ]
            [ H.h3 [] [ H.text label ]
            , H.strong [ class "meuastral-cycle__value" ] [ H.text today ]
            ]
        , bioChart period color ageInDays summary
        , H.p [ class "meuastral-cycle__description" ] [ H.text position, H.br [] [], H.text tooltip ]
        ]


interval : Int
interval =
    30


bioChart : Float -> String -> Int -> String -> Html msg
bioChart period color ageInDays summary =
    C.chart
        [ CA.height 60
        , CA.width 200
        , CA.htmlAttrs
            [ HA.attribute "role" "img"
            , HA.attribute "aria-label" summary
            ]
        , CA.padding { top = 5, bottom = 5, left = 12, right = 12 }
        , CA.range [ CA.lowest (negate (toFloat interval)) CA.exactly, CA.highest 0 CA.exactly ]
        , CA.domain [ CA.lowest -1 CA.exactly, CA.highest 1 CA.exactly ]
        ]
        [ C.xAxis [ CA.noArrow, CA.width 0.75, CA.color "var(--ma-control)" ]
        , C.series .x
            [ C.interpolated .y [ CA.monotone, CA.width 2, CA.color color ] []
                |> C.variation
                    (\_ point ->
                        if point.x == 0 then
                            [ CA.circle, CA.size 7, CA.color color ]

                        else
                            []
                    )
            ]
            (bioSeries period ageInDays)
        ]


bioValue : Float -> Int -> String
bioValue period ageInDays =
    R.round 2 (100 * sin (2.0 * pi * toFloat ageInDays / period))


bioSeries : Float -> Int -> List { x : Float, y : Float }
bioSeries period ageInDays =
    let
        bioDay : Float -> { x : Float, y : Float }
        bioDay n =
            { x = n - toFloat ageInDays
            , y = sin (2.0 * pi * n / period)
            }
    in
    List.range (ageInDays - interval) ageInDays
        |> List.map toFloat
        |> List.map bioDay
