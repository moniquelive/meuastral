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
    Main.init
        { isHome = False
        , initialTab = "biorhythm"
        , initialSign = Nothing
        , userBirthday = Nothing
        , locale = "en"
        , readingLinks =
            [ ( "guide-biorhythm-cycles", "/en/guides/how-to-read-biorhythm-cycles/" )
            , ( "guide-ascended-masters-rays", "/en/guides/ascended-masters-and-rays/" )
            ]
        }
        |> Tuple.first
        |> step (GotToday (Date.fromCalendarDate 2026 Sep 8))


home : String -> Main.Model
home locale =
    Main.init { isHome = True, initialTab = "horoscope", initialSign = Nothing, userBirthday = Nothing, locale = locale, readingLinks = [] }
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
                    |> Query.has [ text "Horóscopo por signo", text "Sem data de nascimento", text "Data de nascimento (dd/mm/aaaa)", text "Ver leitura completa", attribute (HA.attribute "inputmode" "numeric") ]
        , test "the English home offers a sign without a date" <|
            \_ ->
                home "en"
                    |> Main.view
                    |> Query.fromHtml
                    |> Query.find [ tag "button", class "meuastral-choice__sign" ]
                    |> Query.has [ text "Horoscope by sign", text "No birth date needed" ]
        , test "ambiguous home dates follow the visible locale" <|
            \_ ->
                [ home "pt-BR", home "en" ]
                    |> List.map (step (EditBirthday "03/04/1992") >> step ApplyBirthday >> .selectedHoroscopeId)
                    |> Expect.equal [ Just "aries", Just "pisces" ]
        , test "tool pages describe the requested action and keep the local date format visible" <|
            \_ ->
                initial
                    |> Main.view
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ text "Calculate my biorhythm", text "Birth date (mm/dd/yyyy)" ]
                        , Query.hasNot [ class "meuastral-choice" ]
                        ]
        , test "secondary pages opened on the horoscope also offer the choice of a sign" <|
            \_ ->
                { initial | activeTab = HoroscopeTab }
                    |> Main.view
                    |> Query.fromHtml
                    |> Query.has [ text "Horoscope by sign", text "View my reading" ]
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
        , test "the sign picker has a way back and keeps an unfinished birthday" <|
            \_ ->
                home "pt-BR"
                    |> step (EditBirthday "2512")
                    |> step ChooseSign
                    |> Expect.all
                        [ Main.view >> Query.fromHtml >> Query.has [ text "Voltar", text "Escolha seu signo" ]
                        , Main.view >> Query.fromHtml >> Query.hasNot [ tag "form" ]
                        , step CloseSignPicker >> Main.view >> Query.fromHtml >> Query.has [ tag "input", attribute (HA.value "2512") ]
                        ]
        , test "a sign-only reading offers one path to the full reading without empty sections" <|
            \_ ->
                home "en"
                    |> step ChooseSign
                    |> step (SelectHoroscopeId "aries")
                    |> Main.view
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ text "Enter your birth date to see your master and biorhythm too.", text "View full reading" ]
                        , Query.hasNot [ tag "nav" ]
                        ]
        , test "the sign link follows the selected reading and stays out of the picker" <|
            \_ ->
                let
                    leao =
                        attribute (HA.href "/horoscopo/leao/")

                    reading =
                        Main.init
                            { isHome = True
                            , initialTab = "horoscope"
                            , initialSign = Just "leo"
                            , userBirthday = Nothing
                            , locale = "pt-BR"
                            , readingLinks = [ ( "horoscope-leo", "/horoscopo/leao/" ), ( "horoscope-taurus", "/horoscopo/touro/" ) ]
                            }
                            |> Tuple.first
                            |> step (GotHoroscope (Ok [ { id = "leo", name = "Leão", resume = "Hoje." }, { id = "taurus", name = "Touro", resume = "Hoje." } ]))
                in
                reading
                    |> Expect.all
                        [ Main.view >> Query.fromHtml >> Query.find [ leao ] >> Query.has [ text "Conheça o signo de Leão" ]
                        , step ChooseSign >> Main.view >> Query.fromHtml >> Query.hasNot [ leao ]
                        , step (SelectHoroscopeId "taurus") >> Main.view >> Query.fromHtml >> Query.has [ attribute (HA.href "/horoscopo/touro/"), text "Conheça o signo de Touro" ]
                        ]
        , test "cancelling a sign change returns to the same horoscope" <|
            \_ ->
                home "en"
                    |> step ChooseSign
                    |> step (SelectHoroscopeId "taurus")
                    |> step ChooseSign
                    |> step CloseSignPicker
                    |> (\model -> ( model.isDatePickerOpen, model.isSignPickerOpen, model.selectedHoroscopeId ))
                    |> Expect.equal ( False, False, Just "taurus" )
        , test "escape cannot dismiss the initial birthday form" <|
            \_ ->
                home "pt-BR"
                    |> step CloseDatePicker
                    |> .isDatePickerOpen
                    |> Expect.equal True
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
        , test "the numeric keyboard shows a formatted date before saving" <|
            \_ ->
                home "pt-BR"
                    |> step (EditBirthday "25121990")
                    |> (\model -> ( model.birthdayInput, model.selectedDate, (step ApplyBirthday model).selectedDate ))
                    |> Expect.equal ( "25/12/1990", Nothing, Just (Date.fromCalendarDate 1990 Dec 25) )
        , test "future birthday is rejected without updating the reading" <|
            \_ ->
                initial
                    |> step (EditBirthday "09/09/2026")
                    |> step ApplyBirthday
                    |> (\model -> ( model.selectedDate, model.birthdayError ))
                    |> Expect.equal ( Nothing, Just "Choose today’s date or an earlier one." )
        , test "an invalid date has a localized message that clears on input" <|
            \_ ->
                home "pt-BR"
                    |> step (EditBirthday "31/02/1990")
                    |> step ApplyBirthday
                    |> Expect.all
                        [ Main.view >> Query.fromHtml >> Query.has [ attribute (HA.attribute "aria-invalid" "true"), text "Confira o dia, o mês e o ano." ]
                        , step (EditBirthday "28/02/1990") >> .birthdayError >> Expect.equal Nothing
                        ]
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
        , test "a saved birthday waits for the local date before showing cycle values" <|
            \_ ->
                Main.init { isHome = True, initialTab = "horoscope", initialSign = Nothing, userBirthday = Just "1990-12-25", locale = "pt-BR", readingLinks = [] }
                    |> Tuple.first
                    |> Main.view
                    |> Query.fromHtml
                    |> Expect.all
                        [ Query.has [ text "Preparando sua leitura…" ]
                        , Query.hasNot [ text "0 dias de vida.", class "meuastral-cycles" ]
                        ]
        , test "future stored birthday is ignored when the local date arrives" <|
            \_ ->
                Main.init { isHome = False, initialTab = "biorhythm", initialSign = Nothing, userBirthday = Just "2099-01-01", locale = "en", readingLinks = [] }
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
                { initial | activeTab = AscentMasterTab }
                    |> step ChooseSign
                    |> step (SelectHoroscopeId "aries")
                    |> step ToggleDatePicker
                    |> step (EditBirthday "06/15/1990")
                    |> step ApplyBirthday
                    |> (\model -> ( model.activeTab, model.selectedHoroscopeId, model.isManualSign ))
                    |> Expect.equal ( AscentMasterTab, Just "gemini", False )
        , test "a saved manual sign survives date and provider initialization" <|
            \_ ->
                Main.init { isHome = True, initialTab = "horoscope", initialSign = Just "taurus", userBirthday = Just "1990-06-15", locale = "en", readingLinks = [] }
                    |> Tuple.first
                    |> step (GotToday (Date.fromCalendarDate 2026 Sep 8))
                    |> step (GotHoroscope (Ok [ { id = "taurus", name = "Taurus", resume = "Reading" } ]))
                    |> (\model -> ( model.selectedHoroscopeId, model.isManualSign, model.isDatePickerOpen ))
                    |> Expect.equal ( Just "taurus", True, False )
        , test "a birthday reveals all three readings together with links to each section" <|
            \_ ->
                initial
                    |> step (EditBirthday "06/15/1990")
                    |> step ApplyBirthday
                    |> Main.view
                    |> Query.fromHtml
                    |> Query.has
                        [ text "Horoscope"
                        , text "Ascended Master"
                        , text "Biorhythm"
                        , text "Physical"
                        , attribute (HA.href "#reading-horoscope")
                        , attribute (HA.href "#reading-master")
                        , attribute (HA.href "#reading-biorhythm")
                        , attribute (HA.href "/en/guides/ascended-masters-and-rays/")
                        , attribute (HA.href "/en/guides/how-to-read-biorhythm-cycles/")
                        ]
        ]
