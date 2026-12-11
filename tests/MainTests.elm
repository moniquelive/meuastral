module MainTests exposing (all)

import Date
import DatePicker
import Expect
import Html.Attributes as HA
import Main exposing (Msg(..), WidgetTab(..))
import Test exposing (Test, describe, test)
import Test.Html.Query as Query
import Test.Html.Selector exposing (attribute, class, tag, text)
import Time exposing (Month(..))


initial : Main.Model
initial =
    Main.init { isHome = False, initialTab = "biorhythm", initialSign = Nothing, userBirthday = Nothing, locale = "en" }
        |> Tuple.first
        |> step (GotToday (Date.fromCalendarDate 2026 Sep 8))


home : String -> Main.Model
home locale =
    Main.init { isHome = True, initialTab = "horoscope", initialSign = Nothing, userBirthday = Nothing, locale = locale }
        |> Tuple.first
        |> step (GotToday (Date.fromCalendarDate 2026 Sep 8))


step : Main.Msg -> Main.Model -> Main.Model
step msg model =
    Main.update msg model |> Tuple.first


all : Test
all =
    describe "Birthday and reading interactions"
        [ test "the Portuguese home keeps the format visible while typing and describes both paths" <|
            \_ ->
                home "pt-BR"
                    |> step (EditBirthday "03/04/1992")
                    |> Main.view
                    |> Query.fromHtml
                    |> Query.has [ text "Escolher signo", text "Horóscopo · Sem data", text "Data de nascimento (dd/mm/aaaa)", text "Ver leitura completa" ]
        , test "the English home offers a sign without a date" <|
            \_ ->
                home "en"
                    |> Main.view
                    |> Query.fromHtml
                    |> Query.find [ tag "button", class "meuastral-choice__sign" ]
                    |> Query.has [ text "Choose a sign", text "Horoscope · No birth date" ]
        , test "ambiguous home dates follow the visible locale" <|
            \_ ->
                [ home "pt-BR", home "en" ]
                    |> List.map (step (EditBirthday "03/04/1992") >> step ApplyBirthday >> .selectedHoroscopeId)
                    |> Expect.equal [ Just "aries", Just "pisces" ]
        , test "secondary pages keep the original controls even when opened on the horoscope" <|
            \_ ->
                { initial | activeTab = HoroscopeTab }
                    |> Main.view
                    |> Query.fromHtml
                    |> Query.has [ text "Choose my sign", text "View my reading" ]
        , test "the home choice stays out of the sign picker and existing readings" <|
            \_ ->
                let
                    noChoice model =
                        model |> Main.view |> Query.fromHtml |> Query.hasNot [ class "meuastral-choice" ]
                in
                home "en"
                    |> Expect.all
                        [ step ChooseSign >> noChoice
                        , step ChooseSign >> step (SelectHoroscopeId "taurus") >> step ToggleDatePicker >> noChoice
                        , step (EditBirthday "03/04/1992") >> step ApplyBirthday >> step ToggleDatePicker >> noChoice
                        ]
        , test "a sign-only reading asks for a birthday before calculating cycles" <|
            \_ ->
                initial
                    |> step (SelectHoroscopeId "aries")
                    |> Main.view
                    |> Query.fromHtml
                    |> Query.has [ text "Choose your birth date to discover this reading." ]
        , test "the calendar starts collapsed and opens immediately when editing a saved birthday" <|
            \_ ->
                let
                    openCalendar =
                        [ tag "details", class "meuastral-calendar", attribute (HA.attribute "open" "") ]
                in
                home "pt-BR"
                    |> Expect.all
                        [ Main.view >> Query.fromHtml >> Query.hasNot openCalendar
                        , step (EditBirthday "03/04/1992")
                            >> step ApplyBirthday
                            >> step ToggleDatePicker
                            >> Main.view
                            >> Query.fromHtml
                            >> Query.has openCalendar
                        ]
        , test "cancelling month navigation restores the saved month on the next edit" <|
            \_ ->
                home "en"
                    |> step (EditBirthday "03/04/1992")
                    |> step ApplyBirthday
                    |> step ToggleDatePicker
                    |> step (DatePickerMsg (DatePicker.NextMonth (Date.fromCalendarDate 1992 Apr 1)))
                    |> step CloseDatePicker
                    |> step ToggleDatePicker
                    |> (\model -> Maybe.map Date.month model.datePickerData.indexDate)
                    |> Expect.equal (Just Mar)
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
                Main.init { isHome = False, initialTab = "biorhythm", initialSign = Nothing, userBirthday = Just "2099-01-01", locale = "en" }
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
                Main.init { isHome = True, initialTab = "horoscope", initialSign = Just "taurus", userBirthday = Just "1990-06-15", locale = "en" }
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
