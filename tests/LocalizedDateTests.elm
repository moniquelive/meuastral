module LocalizedDateTests exposing (all)

import Date exposing (fromCalendarDate)
import Expect
import Locale
import LocalizedDate
import Test exposing (Test, describe, test)
import Time exposing (Month(..))


all : Test
all =
    describe "LocalizedDate"
        [ test "formats Portuguese numeric dates as day/month/year" <|
            \_ ->
                fromCalendarDate 1977 May 3
                    |> LocalizedDate.numeric (Locale.fromString "pt-BR")
                    |> Expect.equal "3/5/1977"
        , test "formats English numeric dates as month/day/year" <|
            \_ ->
                fromCalendarDate 1977 May 3
                    |> LocalizedDate.numeric (Locale.fromString "en-US")
                    |> Expect.equal "5/3/1977"
        , test "formats a birthday field using the page locale" <|
            \_ ->
                [ LocalizedDate.input (Locale.fromString "pt-BR") (fromCalendarDate 1977 May 3)
                , LocalizedDate.input (Locale.fromString "en-US") (fromCalendarDate 1977 May 3)
                ]
                    |> Expect.equal [ "03/05/1977", "05/03/1977" ]
        , test "parses day first in Portuguese and month first in English" <|
            \_ ->
                [ LocalizedDate.fromInput (Locale.fromString "pt-BR") "03/05/1977"
                , LocalizedDate.fromInput (Locale.fromString "en-US") "05/03/1977"
                ]
                    |> Expect.equal [ Ok (fromCalendarDate 1977 May 3), Ok (fromCalendarDate 1977 May 3) ]
        , test "accepts eight digits from a numeric keyboard in the same local order" <|
            \_ ->
                [ LocalizedDate.fromInput (Locale.fromString "pt-BR") "03051977"
                , LocalizedDate.fromInput (Locale.fromString "en-US") "05031977"
                ]
                    |> Expect.equal [ Ok (fromCalendarDate 1977 May 3), Ok (fromCalendarDate 1977 May 3) ]
        , test "rejects impossible dates and incomplete or malformed years" <|
            \_ ->
                [ "31/02/1990", "03/05/77", "3x/05/1977", "", "29/02/2025", "31021990", "3011990", "12341990" ]
                    |> List.map (LocalizedDate.fromInput (Locale.fromString "pt-BR") >> Result.toMaybe)
                    |> List.filterMap identity
                    |> Expect.equal []
        , test "accepts a leap day" <|
            \_ ->
                LocalizedDate.fromInput (Locale.fromString "pt-BR") "29/02/2024"
                    |> Expect.equal (Ok (fromCalendarDate 2024 Feb 29))
        ]
