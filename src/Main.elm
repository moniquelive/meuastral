-- vim: tw=0


module Main exposing (Model, Msg(..), WidgetTab(..), init, main, update, view)

import AscentMasterView
import AscentMasters as AM exposing (CosmicRay)
import BiorhythmView
import BirthdayCalendar
import Browser exposing (element)
import Browser.Dom
import Date exposing (Date, Unit(..))
import DatePicker exposing (Msg(..))
import DatePickerProps
import Dict
import Horoscope exposing (Horoscope, HoroscopeId, defaultHoroscope)
import HoroscopeApi
import HoroscopeRanges
import HoroscopeView
import Html as H exposing (Html, div)
import Html.Attributes as HA exposing (class)
import Html.Events as HE
import Http
import Json.Decode as Decode
import Locale
import LocalizedDate
import Ports
import Task
import Time exposing (Month(..), Weekday(..))



---- MODEL ----


type alias Model =
    { isHome : Bool
    , today : Maybe Date
    , datePickerData : DatePicker.Model
    , selectedDate : Maybe Date
    , horoscopes : List Horoscope
    , horoscopeStatus : HoroscopeStatus
    , selectedHoroscopeId : Maybe HoroscopeId
    , ascentMaster : Maybe CosmicRay
    , locale : Locale.Locale
    , activeTab : WidgetTab
    , birthdayInput : String
    , birthdayError : Bool
    , isDatePickerOpen : Bool
    , isSignPickerOpen : Bool
    , isManualSign : Bool
    }


type HoroscopeStatus
    = LoadingHoroscope
    | RetryingHoroscope
    | HoroscopeReady
    | HoroscopeUnavailable


type WidgetTab
    = HoroscopeTab
    | AscentMasterTab
    | BiorhythmTab


widgetTabFromString : String -> WidgetTab
widgetTabFromString value =
    case value of
        "biorhythm" ->
            BiorhythmTab

        "master" ->
            AscentMasterTab

        _ ->
            HoroscopeTab


type alias Flags =
    { isHome : Bool
    , initialTab : String
    , userBirthday : Maybe String
    , initialSign : Maybe String
    , locale : String
    }


init : Flags -> ( Model, Cmd Msg )
init flags =
    let
        locale =
            Locale.fromString flags.locale

        initialTab =
            widgetTabFromString flags.initialTab

        initialSign =
            flags.initialSign
                |> Maybe.andThen
                    (\sign ->
                        if List.member sign (List.map Tuple.first (HoroscopeRanges.ranges 2000)) then
                            Just sign

                        else
                            Nothing
                    )

        defaultCmds =
            [ Date.today |> Task.perform GotToday
            , HoroscopeApi.request locale GotHoroscope
            ]

        userBirthdayResult =
            Maybe.map Date.fromIsoString flags.userBirthday
                |> Maybe.andThen Result.toMaybe
    in
    case userBirthdayResult of
        Nothing ->
            let
                ( datePickerData, datePickerInitCmd ) =
                    DatePicker.init "my-datepicker-id"
            in
            ( { isHome = flags.isHome
              , today = Nothing
              , datePickerData = datePickerData
              , selectedDate = Nothing
              , horoscopes = []
              , horoscopeStatus = LoadingHoroscope
              , selectedHoroscopeId = initialSign
              , ascentMaster = Nothing
              , locale = locale
              , activeTab = initialTab
              , birthdayInput = ""
              , birthdayError = False
              , isDatePickerOpen = initialSign == Nothing
              , isSignPickerOpen = False
              , isManualSign = initialSign /= Nothing
              }
            , Cmd.batch
                (Cmd.map DatePickerMsg datePickerInitCmd :: defaultCmds)
            )

        Just userDoB ->
            let
                datePickerData =
                    DatePicker.initFromDate "my-datepicker-id" userDoB
            in
            ( { isHome = flags.isHome
              , today = Nothing
              , datePickerData = datePickerData
              , selectedDate = Just userDoB
              , horoscopes = []
              , horoscopeStatus = LoadingHoroscope
              , selectedHoroscopeId = initialSign
              , ascentMaster = AM.for_birthday userDoB
              , locale = locale
              , activeTab = initialTab
              , birthdayInput = LocalizedDate.input locale userDoB
              , birthdayError = False
              , isDatePickerOpen = False
              , isSignPickerOpen = False
              , isManualSign = initialSign /= Nothing
              }
            , Cmd.batch defaultCmds
            )



---- PROGRAM ----


main : Program Flags Model Msg
main =
    element
        { view = view
        , init = \flags -> init flags
        , update = update
        , subscriptions = always Sub.none
        }



---- UPDATE ----


type Msg
    = GotToday Date
    | DatePickerMsg DatePicker.Msg
    | GotHoroscope (Result Http.Error (List Horoscope))
    | SelectHoroscopeId HoroscopeId
    | SelectWidgetTab WidgetTab
    | ChooseSign
    | ToggleDatePicker
    | EditBirthday String
    | ApplyBirthday
    | CloseDatePicker
    | RetryHoroscope
    | FocusFinished (Result Browser.Dom.Error ())


update : Msg -> Model -> ( Model, Cmd Msg )
update msg model =
    case msg of
        GotToday today ->
            let
                newModel =
                    { model
                        | today = Just today
                        , selectedDate =
                            model.selectedDate
                                |> Maybe.andThen
                                    (\date ->
                                        if DatePickerProps.canSelectBirthday (Just today) date then
                                            Just date

                                        else
                                            Nothing
                                    )
                    }

                validated =
                    { newModel
                        | selectedHoroscopeId = preferredHoroscopeId model newModel.selectedDate
                        , ascentMaster = Maybe.andThen AM.for_birthday newModel.selectedDate
                        , isDatePickerOpen = model.isDatePickerOpen || (model.selectedDate /= Nothing && newModel.selectedDate == Nothing)
                    }
            in
            ( validated, rememberReading validated )

        DatePickerMsg datePickerMsg ->
            DatePicker.update datePickerMsg model.datePickerData
                -- set the data returned from datePickerUpdate. Don't discard the command!
                |> (\( data, cmd ) ->
                        let
                            pickedCalendarDay =
                                case datePickerMsg of
                                    DateSelected _ _ ->
                                        model.datePickerData.selectionMode == data.selectionMode

                                    _ ->
                                        False
                        in
                        if pickedCalendarDay then
                            case data.selectedDate of
                                Just birthday ->
                                    if DatePickerProps.canSelectBirthday model.today birthday then
                                        applyBirthday birthday { model | datePickerData = data }

                                    else
                                        ( model, Cmd.none )

                                Nothing ->
                                    ( model, Cmd.none )

                        else
                            ( { model | datePickerData = data }, Cmd.map DatePickerMsg cmd )
                   )

        GotHoroscope result ->
            case result of
                Err _ ->
                    ( { model | horoscopeStatus = HoroscopeUnavailable }, Cmd.none )

                Ok horoscopes ->
                    ( { model
                        | horoscopes = horoscopes
                        , horoscopeStatus =
                            if List.isEmpty horoscopes then
                                HoroscopeUnavailable

                            else
                                HoroscopeReady
                        , selectedHoroscopeId = preferredHoroscopeId model model.selectedDate
                      }
                    , if model.horoscopeStatus == RetryingHoroscope && not (List.isEmpty horoscopes) then
                        Browser.Dom.focus
                            (if model.isSignPickerOpen then
                                "sign-picker"

                             else
                                readingId HoroscopeTab
                            )
                            |> Task.attempt FocusFinished

                      else
                        Cmd.none
                    )

        SelectHoroscopeId horoscopeId ->
            let
                selected =
                    { model | selectedHoroscopeId = Just horoscopeId, isSignPickerOpen = False, isDatePickerOpen = False, isManualSign = True }
            in
            ( selected, Cmd.batch [ rememberReading selected, focusReading HoroscopeTab ] )

        ChooseSign ->
            ( { model | activeTab = HoroscopeTab, isDatePickerOpen = False, isSignPickerOpen = True }
            , Browser.Dom.focus "sign-picker" |> Task.attempt FocusFinished
            )

        SelectWidgetTab tab ->
            let
                selected =
                    { model | activeTab = tab, isSignPickerOpen = False }
            in
            update ToggleDatePicker selected

        ToggleDatePicker ->
            if model.isDatePickerOpen then
                update CloseDatePicker model

            else
                let
                    editing =
                        { model | isDatePickerOpen = True, isSignPickerOpen = False, birthdayError = False }
                in
                case model.selectedDate of
                    Just birthday ->
                        ( { editing
                            | birthdayInput = LocalizedDate.input model.locale birthday
                            , datePickerData = DatePicker.initFromDate "my-datepicker-id" birthday
                          }
                        , Browser.Dom.focus "birthday-calendar-panel" |> Task.attempt FocusFinished
                        )

                    Nothing ->
                        ( { editing | birthdayInput = "" }
                        , Browser.Dom.focus "birthday-input" |> Task.attempt FocusFinished
                        )

        EditBirthday value ->
            ( { model | birthdayInput = value, birthdayError = False }, Cmd.none )

        ApplyBirthday ->
            case LocalizedDate.fromInput model.locale model.birthdayInput of
                Ok birthday ->
                    if DatePickerProps.canSelectBirthday model.today birthday then
                        applyBirthday birthday model

                    else
                        ( { model | birthdayError = True }, Browser.Dom.focus "birthday-input" |> Task.attempt FocusFinished )

                Err _ ->
                    ( { model | birthdayError = True }, Browser.Dom.focus "birthday-input" |> Task.attempt FocusFinished )

        CloseDatePicker ->
            ( { model | isDatePickerOpen = False }, Browser.Dom.focus "birthday-toggle" |> Task.attempt FocusFinished )

        RetryHoroscope ->
            ( { model | horoscopeStatus = RetryingHoroscope }, HoroscopeApi.request model.locale GotHoroscope )

        FocusFinished _ ->
            ( model, Cmd.none )


applyBirthday : Date -> Model -> ( Model, Cmd Msg )
applyBirthday birthday model =
    let
        selected =
            { model
                | selectedDate = Just birthday
                , selectedHoroscopeId = horoscopeIdForDate (Just birthday)
                , ascentMaster = AM.for_birthday birthday
                , datePickerData = DatePicker.initFromDate "my-datepicker-id" birthday
                , birthdayInput = LocalizedDate.input model.locale birthday
                , birthdayError = False
                , isDatePickerOpen = False
                , isSignPickerOpen = False
                , isManualSign = False
            }
    in
    ( selected, Cmd.batch [ saveDoB birthday, rememberReading selected, focusReading selected.activeTab ] )


focusReading : WidgetTab -> Cmd Msg
focusReading area =
    Browser.Dom.focus (readingId area) |> Task.attempt FocusFinished


rememberReading : Model -> Cmd Msg
rememberReading model =
    Ports.storeReading
        { tab =
            case model.activeTab of
                HoroscopeTab ->
                    "horoscope"

                AscentMasterTab ->
                    "master"

                BiorhythmTab ->
                    "biorhythm"
        , sign =
            if model.isManualSign then
                model.selectedHoroscopeId

            else
                Nothing
        , birthday = Maybe.map Date.toIsoString model.selectedDate
        }


preferredHoroscopeId : Model -> Maybe Date -> Maybe HoroscopeId
preferredHoroscopeId model date =
    if model.isManualSign then
        model.selectedHoroscopeId

    else
        horoscopeIdForDate date


selectedDateOrToday : Model -> Maybe Date
selectedDateOrToday model =
    case model.selectedDate of
        Just date ->
            Just date

        Nothing ->
            model.today


horoscopeIdForDate : Maybe Date -> Maybe HoroscopeId
horoscopeIdForDate maybeDate =
    Maybe.andThen horoscopeIdFromDate maybeDate


horoscopeIdFromDate : Date -> Maybe HoroscopeId
horoscopeIdFromDate date =
    let
        from =
            Tuple.second >> Tuple.first

        to =
            Tuple.second >> Tuple.second

        horoscopeName tuple =
            Maybe.map Tuple.first tuple
    in
    HoroscopeRanges.ranges (Date.year date)
        |> List.filter (\e -> Date.isBetween (from e) (to e) date)
        |> List.head
        |> horoscopeName


selectedHoroscope : Model -> Horoscope
selectedHoroscope model =
    model.selectedHoroscopeId
        |> Maybe.andThen (\id -> Dict.get id (horoscopeIndex model.horoscopes))
        |> Maybe.withDefault defaultHoroscope


horoscopeIndex : List Horoscope -> Dict.Dict HoroscopeId Horoscope
horoscopeIndex horoscopes =
    Dict.fromList (List.map (\entry -> ( entry.id, entry )) horoscopes)



---- VIEW ----


view : Model -> Html Msg
view model =
    div [ HA.classList [ ( "meuastral-widget min-w-0", True ), ( "meuastral-widget--reading", model.selectedDate /= Nothing || model.selectedHoroscopeId /= Nothing ) ] ]
        [ dobControl model
        , if model.selectedDate /= Nothing || model.selectedHoroscopeId /= Nothing || model.isSignPickerOpen then
            readingSections model

          else
            H.text ""
        ]



---- VIEW Helpers ----


homeChoice : Locale.Copy -> Html Msg
homeChoice copy =
    div [ class "meuastral-choice" ]
        [ H.button [ HA.type_ "button", class "meuastral-choice__sign", HE.onClick ChooseSign ]
            [ H.strong [] [ H.text copy.homeSignLabel ]
            , H.span [] [ H.text copy.homeSignHint ]
            ]
        , div [ class "meuastral-choice__divider" ] [ H.text copy.alternative ]
        , H.h2 [] [ H.text copy.fullReadingTitle ]
        , H.p [] [ H.text copy.fullReadingIncludes ]
        ]


dobControl : Model -> Html Msg
dobControl model =
    let
        localizedCopy =
            Locale.copy model.locale

        canChooseSign =
            model.selectedDate == Nothing && not model.isSignPickerOpen && model.selectedHoroscopeId == Nothing

        showHomeChoice =
            model.isHome && canChooseSign && model.activeTab == HoroscopeTab

        inputLabel =
            if showHomeChoice then
                localizedCopy.birthdayInputLabel ++ " (" ++ localizedCopy.birthdayInputFormat ++ ")"

            else
                localizedCopy.birthdayInputLabel

        placeholder =
            if showHomeChoice then
                localizedCopy.birthdayExample

            else
                localizedCopy.birthdayInputFormat

        submitLabel =
            if showHomeChoice then
                localizedCopy.fullReadingAction

            else if model.selectedDate == Nothing then
                localizedCopy.applyBirthdayLabel

            else
                localizedCopy.updateReadingLabel

        editingBirthday =
            model.selectedDate /= Nothing

        calendar expanded =
            H.details
                (if expanded then
                    [ class "meuastral-calendar", HA.id "birthday-calendar-panel", HA.tabindex -1, HA.attribute "open" "" ]

                 else
                    [ class "meuastral-calendar" ]
                )
                [ H.summary [] [ H.text localizedCopy.calendarLabel ]
                , H.p [ class "meuastral-calendar-hint" ] [ H.text localizedCopy.calendarHint ]
                , div [ class "meuastral-date-picker" ]
                    [ BirthdayCalendar.view model.locale model.today model.selectedDate model.datePickerData |> H.map DatePickerMsg ]
                ]

        signEntry =
            if canChooseSign && not showHomeChoice then
                H.button [ HA.type_ "button", class "meuastral-action meuastral-action--secondary", HE.onClick ChooseSign ] [ H.text localizedCopy.chooseSignLabel ]

            else
                H.text ""
    in
    H.section [ class "meuastral-date-control min-w-0" ]
        [ H.button
            [ class "meuastral-date-toggle"
            , HA.hidden (model.selectedDate == Nothing && model.isDatePickerOpen)
            , HA.id "birthday-toggle"
            , HA.type_ "button"
            , HA.attribute "aria-expanded" (boolAttribute model.isDatePickerOpen)
            , HA.attribute "aria-controls" "meuastral-date-picker"
            , HE.onClick ToggleDatePicker
            ]
            [ H.span [ class "meuastral-date-toggle__label" ] [ H.text localizedCopy.birthdayTitle ]
            , H.span [ class "meuastral-date-toggle__value" ]
                [ if model.selectedDate == Nothing then
                    H.text localizedCopy.chooseBirthdayLabel

                  else
                    formatDob model
                ]
            , H.span [ class "meuastral-date-toggle__meta" ]
                (if model.selectedDate == Nothing then
                    [ H.text localizedCopy.birthdayHint ]

                 else
                    [ daysSince model, H.text localizedCopy.daysSuffix ]
                )
            , H.span [ class "meuastral-date-toggle__action" ]
                [ H.text
                    (if model.isDatePickerOpen then
                        localizedCopy.cancelLabel

                     else if model.selectedDate == Nothing then
                        localizedCopy.chooseDateAction

                     else
                        localizedCopy.changeBirthdayLabel
                    )
                ]
            ]
        , div
            [ HA.id "meuastral-date-picker"
            , HA.hidden (not model.isDatePickerOpen)
            , HE.on "keydown"
                (Decode.field "key" Decode.string
                    |> Decode.andThen
                        (\key ->
                            if key == "Escape" then
                                Decode.succeed CloseDatePicker

                            else
                                Decode.fail "Not Escape"
                        )
                )
            ]
            (if model.isDatePickerOpen then
                [ if editingBirthday then
                    calendar True

                  else if showHomeChoice then
                    homeChoice localizedCopy

                  else
                    H.text ""
                , H.form
                    [ class "meuastral-date-form"
                    , HA.novalidate True
                    , HE.onSubmit ApplyBirthday
                    ]
                    [ H.label [ HA.for "birthday-input" ] [ H.text inputLabel ]
                    , H.input
                        [ HA.id "birthday-input"
                        , HA.type_ "text"
                        , HA.placeholder placeholder
                        , HA.attribute "autocomplete" "bday"
                        , HA.required True
                        , HA.value model.birthdayInput
                        , HE.onInput EditBirthday
                        , HA.attribute "aria-describedby" "birthday-hint"
                        , HA.attribute "aria-invalid" (boolAttribute model.birthdayError)
                        ]
                        []
                    , H.p [ HA.id "birthday-hint", HA.attribute "aria-live" "polite" ]
                        [ H.text
                            (if model.birthdayError then
                                localizedCopy.invalidBirthday

                             else
                                localizedCopy.birthdayHint
                            )
                        ]
                    , div [ class "meuastral-date-form__actions" ]
                        [ H.button [ HA.type_ "submit", class "meuastral-action" ]
                            [ H.text submitLabel ]
                        , if model.selectedDate /= Nothing || model.selectedHoroscopeId /= Nothing then
                            H.button [ HA.type_ "button", class "meuastral-action meuastral-action--secondary", HE.onClick CloseDatePicker ] [ H.text localizedCopy.cancelLabel ]

                          else
                            H.text ""
                        ]
                    ]
                , signEntry
                , if editingBirthday then
                    H.text ""

                  else
                    calendar False
                ]

             else
                []
            )
        , if model.isDatePickerOpen then
            H.text ""

          else
            signEntry
        ]


readingSections : Model -> Html Msg
readingSections model =
    let
        copy =
            Locale.copy model.locale

        sections =
            [ ( HoroscopeTab, copy.horoscopeTitle, horoscopePanel model )
            , ( AscentMasterTab, copy.ascentMasterTitle, ascentMasterPanel model )
            , ( BiorhythmTab, copy.biorhythmTitle, biorhythmPanel model )
            ]

        section ( area, title, content ) =
            H.section
                [ class "meuastral-reading-section"
                , HA.attribute "aria-labelledby" (readingId area)
                ]
                [ H.h2 [ HA.id (readingId area), HA.tabindex -1 ] [ H.text title ]
                , content
                ]
    in
    div [ class "meuastral-reading", HA.id "reading-panel" ]
        (List.filter (\( area, _, _ ) -> area == model.activeTab) sections
            ++ List.filter (\( area, _, _ ) -> area /= model.activeTab) sections
            |> List.map section
        )


readingId : WidgetTab -> String
readingId area =
    case area of
        HoroscopeTab ->
            "reading-horoscope"

        AscentMasterTab ->
            "reading-master"

        BiorhythmTab ->
            "reading-biorhythm"


daysSince : Model -> Html Msg
daysSince model =
    ageInDays model
        |> String.fromInt
        |> H.text


ageInDays : Model -> Int
ageInDays model =
    Maybe.map2 (Date.diff Date.Days) (selectedDateOrToday model) model.today
        |> Maybe.withDefault 0


formatDob : Model -> Html Msg
formatDob model =
    selectedDateOrToday model
        |> Maybe.map (LocalizedDate.numeric model.locale)
        |> Maybe.withDefault "--"
        |> H.text


horoscopePanel : Model -> Html Msg
horoscopePanel model =
    let
        localizedCopy =
            Locale.copy model.locale
    in
    div [ class "meuastral-horoscope" ]
        [ H.p [ class "meuastral-reading-date" ]
            [ H.text (localizedCopy.readingDateLabel ++ " " ++ (Maybe.map (LocalizedDate.numeric model.locale) model.today |> Maybe.withDefault "…")) ]
        , if model.selectedHoroscopeId /= Nothing && not model.isSignPickerOpen then
            div [ class "meuastral-sign-summary" ]
                [ H.p []
                    [ H.text
                        (if model.isManualSign then
                            localizedCopy.manualSignLabel

                         else
                            localizedCopy.birthdaySignLabel
                        )
                    ]
                , H.button [ HA.type_ "button", class "meuastral-action meuastral-action--secondary", HE.onClick ChooseSign ] [ H.text localizedCopy.changeSignLabel ]
                ]

          else
            H.text ""
        , if model.horoscopeStatus == HoroscopeReady && Locale.toQueryParam model.locale == "en-US" then
            H.p [ class "meuastral-horoscope__attribution" ]
                [ H.a
                    [ HA.href "https://zodiactimeline.com" ]
                    [ H.text "Horoscopes by Zodiac Timeline" ]
                ]

          else
            H.text ""
        , if model.selectedHoroscopeId == Nothing && not model.isSignPickerOpen then
            H.text ""

          else
            HoroscopeView.content SelectHoroscopeId
                (horoscopeStatusMessage localizedCopy model.horoscopeStatus)
                model.isSignPickerOpen
                (selectedHoroscope model)
                model.horoscopes
        , if model.horoscopeStatus == HoroscopeUnavailable || model.horoscopeStatus == RetryingHoroscope then
            H.button [ HA.type_ "button", class "meuastral-action", HE.onClick RetryHoroscope, HA.disabled (model.horoscopeStatus == RetryingHoroscope) ] [ H.text localizedCopy.retryLabel ]

          else
            H.text ""
        ]


ascentMasterPanel : Model -> Html Msg
ascentMasterPanel model =
    if model.selectedDate == Nothing then
        birthdayPrompt AscentMasterTab model

    else
        AscentMasterView.content model.locale model.ascentMaster


biorhythmPanel : Model -> Html Msg
biorhythmPanel model =
    if model.selectedDate == Nothing then
        birthdayPrompt BiorhythmTab model

    else
        BiorhythmView.content model.locale (ageInDays model)


birthdayPrompt : WidgetTab -> Model -> Html Msg
birthdayPrompt area model =
    div [ class "meuastral-empty" ]
        [ H.p [] [ H.text (Locale.copy model.locale).birthdayRequired ]
        , if model.isDatePickerOpen then
            H.text ""

          else
            H.button [ HA.type_ "button", class "meuastral-action", HE.onClick (SelectWidgetTab area) ]
                [ H.text
                    (if area == AscentMasterTab then
                        (Locale.copy model.locale).masterBirthdayLabel

                     else
                        (Locale.copy model.locale).cycleBirthdayLabel
                    )
                ]
        ]


boolAttribute : Bool -> String
boolAttribute value =
    if value then
        "true"

    else
        "false"



-- comments : Model -> Html Msg
-- comments _ =
--     H.section sectionAttributes
--         [ H.hr [] []
--         , H.h2 [ class "flex justify-center flex-wrap py-4 gap-4 lg:gap-3 text-xl" ] [ H.text "Curtiu o MeuAstral.com? Deixe um recado, dúvida ou sugestão!" ]
--         , H.div [ class "flex justify-center" ]
--             [ H.div
--                 [ class "fb-comments"
--                 , HA.attribute "data-href" "https://developers.facebook.com/docs/plugins/comments#configurator"
--                 , HA.attribute "data-numposts" "5"
--                 , HA.attribute "data-lazy" "true"
--                 ]
--                 []
--             ]
--         ]


horoscopeStatusMessage : Locale.Copy -> HoroscopeStatus -> Maybe String
horoscopeStatusMessage localizedCopy status =
    case status of
        LoadingHoroscope ->
            Just localizedCopy.horoscopeLoading

        RetryingHoroscope ->
            Just localizedCopy.horoscopeLoading

        HoroscopeReady ->
            Nothing

        HoroscopeUnavailable ->
            Just localizedCopy.horoscopeUnavailable


saveDoB : Date -> Cmd msg
saveDoB birthday =
    birthday
        |> Date.toIsoString
        |> Ports.storeDoB
