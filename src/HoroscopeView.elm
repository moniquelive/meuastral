module HoroscopeView exposing (content)

import Horoscope exposing (Horoscope, HoroscopeId)
import Html as H exposing (Html, div)
import Html.Attributes as HA exposing (class)
import Html.Events as HE


content : (HoroscopeId -> msg) -> Maybe String -> Bool -> Horoscope -> List Horoscope -> Html msg
content onSelect statusMessage showSigns selectedHoroscope horoscopes =
    case statusMessage of
        Just message ->
            H.p [ HA.attribute "role" "status" ] [ H.text message ]

        Nothing ->
            if showSigns then
                div [ class "meuastral-signs", HA.id "sign-picker" ]
                    (List.map (horoscopeSymbol onSelect selectedHoroscope.id) horoscopes)

            else
                horoscopeCard selectedHoroscope


horoscopeCard : Horoscope -> Html msg
horoscopeCard horoscopeData =
    H.article [ HA.id "horoscope-reading", HA.attribute "aria-live" "polite" ]
        [ H.h3 []
            [ H.span [ class ("ai " ++ horoscopeData.id), HA.attribute "aria-hidden" "true" ] []
            , H.text horoscopeData.name
            ]
        , H.p [] [ H.text horoscopeData.resume ]
        ]


horoscopeSymbol : (HoroscopeId -> msg) -> HoroscopeId -> Horoscope -> Html msg
horoscopeSymbol onSelect selectedId horoscopeData =
    H.button
        [ class "horoscope-symbol"
        , HA.type_ "button"
        , HA.title horoscopeData.name
        , HA.attribute "aria-label" horoscopeData.name
        , HA.attribute "aria-pressed" (boolAttribute (horoscopeData.id == selectedId))
        , HE.onClick (onSelect horoscopeData.id)
        ]
        [ H.i
            [ class ("ai " ++ horoscopeData.id)
            , HA.attribute "aria-hidden" "true"
            ]
            []
        , H.span [ class "horoscope-symbol__name" ] [ H.text horoscopeData.name ]
        ]


boolAttribute : Bool -> String
boolAttribute value =
    if value then
        "true"

    else
        "false"
