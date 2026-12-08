module MainTests exposing (all)

import Date
import DatePicker
import Expect
import Main exposing (Msg(..), WidgetTab(..))
import Test exposing (Test, describe, test)
import Test.Html.Query as Query
import Test.Html.Selector exposing (text)
import Time exposing (Month(..))


initial : Main.Model
initial =
    Main.init { initialTab = "biorhythm", initialSign = Nothing, userBirthday = Nothing, locale = "en" }
        |> Tuple.first
        |> step (GotToday (Date.fromCalendarDate 2026 Sep 8))


step : Main.Msg -> Main.Model -> Main.Model
step msg model =
    Main.update msg model |> Tuple.first


all : Test
all =
    describe "Birthday and reading interactions"
        [ test "a sign-only reading asks for a birthday before calculating cycles" <|
            \_ ->
                initial
                    |> step (SelectHoroscopeId "aries")
                    |> Main.view
                    |> Query.fromHtml
                    |> Query.has [ text "Choose your birth date to discover this reading." ]
        , test "calendar navigation does not choose a birthday or close the picker" <|
            \_ ->
                initial
                    |> step (DatePickerMsg (DatePicker.PreviousMonth (Date.fromCalendarDate 2026 Sep 8)))
                    |> (\model -> ( model.selectedDate, model.isDatePickerOpen ))
                    |> Expect.equal ( Nothing, True )
        , test "direct date entry commits only when applied" <|
            \_ ->
                initial
                    |> step (EditBirthday "06/15/1990")
                    |> (\model -> ( model.selectedDate, (step ApplyBirthday model).selectedDate, (step ApplyBirthday model).isDatePickerOpen ))
                    |> Expect.equal ( Nothing, Just (Date.fromCalendarDate 1990 Jun 15), False )
        , test "future birthday is rejected without updating the reading" <|
            \_ ->
                initial
                    |> step (EditBirthday "09/09/2026")
                    |> step ApplyBirthday
                    |> (\model -> ( model.selectedDate, model.birthdayError ))
                    |> Expect.equal ( Nothing, True )
        , test "invalid birthday is rejected" <|
            \_ ->
                initial
                    |> step (EditBirthday "02/31/1990")
                    |> step ApplyBirthday
                    |> .birthdayError
                    |> Expect.equal True
        , test "closing the form leaves the existing birthday untouched" <|
            \_ ->
                initial
                    |> step (EditBirthday "06/15/1990")
                    |> step ApplyBirthday
                    |> step ToggleDatePicker
                    |> step (EditBirthday "01/01/2000")
                    |> step CloseDatePicker
                    |> .selectedDate
                    |> Expect.equal (Just (Date.fromCalendarDate 1990 Jun 15))
        , test "future stored birthday is ignored when the local date arrives" <|
            \_ ->
                Main.init { initialTab = "biorhythm", initialSign = Nothing, userBirthday = Just "2099-01-01", locale = "en" }
                    |> Tuple.first
                    |> step (GotHoroscope (Ok [ { id = "capricorn", name = "Capricorn", resume = "Reading" } ]))
                    |> step (GotToday (Date.fromCalendarDate 2026 Sep 8))
                    |> (\model -> ( model.selectedDate, model.selectedHoroscopeId, model.isDatePickerOpen ))
                    |> Expect.equal ( Nothing, Nothing, True )
        , test "a late horoscope response preserves a manually chosen sign" <|
            \_ ->
                initial
                    |> step (SelectHoroscopeId "aries")
                    |> step (GotHoroscope (Ok [ { id = "aries", name = "Aries", resume = "A reading." } ]))
                    |> .selectedHoroscopeId
                    |> Expect.equal (Just "aries")
        , test "a first visit opens the date field without assuming a sign" <|
            \_ ->
                ( initial.isDatePickerOpen, initial.selectedHoroscopeId )
                    |> Expect.equal ( True, Nothing )
        , test "choosing a sign collapses the list and keeps the birthday optional" <|
            \_ ->
                initial
                    |> step ChooseSign
                    |> step (SelectHoroscopeId "taurus")
                    |> (\model -> ( model.selectedDate, model.isSignPickerOpen, model.isManualSign ))
                    |> Expect.equal ( Nothing, False, True )
        , test "applying a birthday preserves the requested area and replaces the manual sign" <|
            \_ ->
                initial
                    |> step (SelectHoroscopeId "aries")
                    |> step (SelectWidgetTab AscentMasterTab)
                    |> step (EditBirthday "06/15/1990")
                    |> step ApplyBirthday
                    |> (\model -> ( model.activeTab, model.selectedHoroscopeId, model.isManualSign ))
                    |> Expect.equal ( AscentMasterTab, Just "gemini", False )
        , test "a saved manual sign survives date and provider initialization" <|
            \_ ->
                Main.init { initialTab = "horoscope", initialSign = Just "taurus", userBirthday = Just "1990-06-15", locale = "en" }
                    |> Tuple.first
                    |> step (GotToday (Date.fromCalendarDate 2026 Sep 8))
                    |> step (GotHoroscope (Ok [ { id = "taurus", name = "Taurus", resume = "Reading" } ]))
                    |> (\model -> ( model.selectedHoroscopeId, model.isManualSign, model.isDatePickerOpen ))
                    |> Expect.equal ( Just "taurus", True, False )
        , test "a birthday reveals all three readings together" <|
            \_ ->
                initial
                    |> step (EditBirthday "06/15/1990")
                    |> step ApplyBirthday
                    |> Main.view
                    |> Query.fromHtml
                    |> Query.has [ text "Horoscope", text "Ascended Master", text "Biorhythm", text "Physical" ]
        ]
