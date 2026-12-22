module LocalizedDate exposing (fromInput, input, numeric, withSeparators)

import Date exposing (Date)
import Locale exposing (Locale)


numeric : Locale -> Date -> String
numeric locale date =
    case Locale.toQueryParam locale of
        "en-US" ->
            monthDayYear date

        _ ->
            dayMonthYear date


dayMonthYear : Date -> String
dayMonthYear date =
    [ Date.day date
    , Date.monthNumber date
    , Date.year date
    ]
        |> List.map String.fromInt
        |> String.join "/"


monthDayYear : Date -> String
monthDayYear date =
    [ Date.monthNumber date
    , Date.day date
    , Date.year date
    ]
        |> List.map String.fromInt
        |> String.join "/"


input : Locale -> Date -> String
input locale date =
    numeric locale date
        |> String.split "/"
        |> List.indexedMap
            (\index part ->
                String.padLeft
                    (if index == 2 then
                        4

                     else
                        2
                    )
                    '0'
                    part
            )
        |> String.join "/"


withSeparators : String -> String
withSeparators value =
    if String.length value == 8 && String.all Char.isDigit value then
        String.join "/" [ String.left 2 value, String.slice 2 4 value, String.right 4 value ]

    else
        value


fromInput : Locale -> String -> Result String Date
fromInput locale value =
    case String.trim value |> withSeparators |> String.split "/" of
        [ first, second, year ] ->
            let
                ( day, month ) =
                    if Locale.toQueryParam locale == "en-US" then
                        ( second, first )

                    else
                        ( first, second )

                validPart part =
                    not (String.isEmpty part) && String.all Char.isDigit part
            in
            if List.all validPart [ first, second, year ] && String.length year == 4 && String.length first <= 2 && String.length second <= 2 then
                Date.fromIsoString (year ++ "-" ++ String.padLeft 2 '0' month ++ "-" ++ String.padLeft 2 '0' day)

            else
                Err "Invalid date"

        _ ->
            Err "Invalid date"
