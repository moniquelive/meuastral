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
    , readingLinks : Dict.Dict String String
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
    , birthdayError : Maybe String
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
    , readingLinks : List ( String, String )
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

        readingLinks =
            Dict.fromList flags.readingLinks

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
              , readingLinks = readingLinks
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
              , birthdayError = Nothing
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
              , readingLinks = readingLinks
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
              , birthdayError = Nothing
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
    | ChooseSign
    | CloseSignPicker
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
                        focusReading HoroscopeTab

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
            ( { model | isDatePickerOpen = False, isSignPickerOpen = True }
            , focusReading HoroscopeTab
            )

        CloseSignPicker ->
            ( { model | isDatePickerOpen = model.selectedHoroscopeId == Nothing, isSignPickerOpen = False }
            , Browser.Dom.focus "choose-sign" |> Task.attempt FocusFinished
            )

        ToggleDatePicker ->
            if model.isDatePickerOpen then
                update CloseDatePicker model

            else
                let
                    editing =
                        { model | isDatePickerOpen = True, isSignPickerOpen = False, birthdayError = Nothing }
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
                        ( editing
                        , Browser.Dom.focus "birthday-input" |> Task.attempt FocusFinished
                        )

        EditBirthday value ->
            ( { model | birthdayInput = LocalizedDate.withSeparators value, birthdayError = Nothing }, Cmd.none )

        ApplyBirthday ->
            let
                copy =
                    Locale.copy model.locale

                reject message =
                    ( { model | birthdayError = Just message }, Browser.Dom.focus "birthday-input" |> Task.attempt FocusFinished )
            in
            case LocalizedDate.fromInput model.locale model.birthdayInput of
                Ok birthday ->
                    if DatePickerProps.canSelectBirthday model.today birthday then
                        applyBirthday birthday model

                    else
                        reject copy.futureBirthday

                Err _ ->
                    reject copy.invalidBirthday

        CloseDatePicker ->
            if model.selectedDate == Nothing && model.selectedHoroscopeId == Nothing then
                ( model, Cmd.none )

            else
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
                , birthdayError = Nothing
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
    let
        copy =
            Locale.copy model.locale
    in
    if model.isDatePickerOpen then
        div [ class "meuastral-widget", onEscape CloseDatePicker ]
            [ if model.activeTab == HoroscopeTab && model.selectedDate == Nothing && model.selectedHoroscopeId == Nothing then
                homeChoice copy

              else if model.isHome || model.selectedHoroscopeId /= Nothing then
                H.h2 [] [ H.text copy.fullReadingTitle ]

              else
                H.text ""
            , birthdayForm model
            ]

    else
        case ( model.selectedDate, model.today ) of
            ( Just birthday, Just today ) ->
                readingSections model birthday today

            ( Just _, Nothing ) ->
                H.p [ HA.attribute "role" "status" ] [ H.text copy.readingLoading ]

            ( Nothing, _ ) ->
                div [ class "meuastral-widget" ]
                    [ horoscopePanel model
                    , if model.isSignPickerOpen then
                        H.text ""

                      else
                        div [ class "meuastral-invite" ]
                            [ H.p [] [ H.text copy.birthdayRequired ]
                            , H.button [ HA.id "birthday-toggle", HA.type_ "button", class "meuastral-action", HE.onClick ToggleDatePicker ]
                                [ H.text copy.fullReadingAction ]
                            ]
                    ]



---- VIEW Helpers ----


onEscape : Msg -> H.Attribute Msg
onEscape msg =
    HE.on "keydown"
        (Decode.field "key" Decode.string
            |> Decode.andThen
                (\key ->
                    if key == "Escape" then
                        Decode.succeed msg

                    else
                        Decode.fail "Not Escape"
                )
        )


homeChoice : Locale.Copy -> Html Msg
homeChoice copy =
    div [ class "meuastral-choice" ]
        [ H.button [ HA.type_ "button", HA.id "choose-sign", class "meuastral-choice__sign", HE.onClick ChooseSign ]
            [ H.span [ class "icon-sun", HA.attribute "aria-hidden" "true" ] []
            , H.strong [] [ H.text copy.homeSignLabel ]
            , H.span [] [ H.text copy.homeSignHint ]
            ]
        , div [ class "meuastral-choice__divider" ] [ H.text copy.alternative ]
        , H.h2 [] [ H.text copy.fullReadingTitle ]
        , H.p [] [ H.text copy.fullReadingIncludes ]
        ]


birthdayForm : Model -> Html Msg
birthdayForm model =
    let
        copy =
            Locale.copy model.locale

        editing =
            model.selectedDate /= Nothing

        invalid =
            model.birthdayError /= Nothing

        submitLabel =
            if editing then
                copy.updateReadingLabel

            else if model.isHome then
                copy.fullReadingAction

            else
                case model.activeTab of
                    BiorhythmTab ->
                        copy.cycleAction

                    AscentMasterTab ->
                        copy.masterAction

                    HoroscopeTab ->
                        copy.applyBirthdayLabel
    in
    H.form [ class "meuastral-date-form", HA.novalidate True, HE.onSubmit ApplyBirthday ]
        [ H.label [ HA.for "birthday-input" ]
            [ H.text (copy.birthdayTitle ++ " (" ++ copy.birthdayInputFormat ++ ")") ]
        , div [ class "meuastral-date-field" ]
            [ H.input
                [ HA.id "birthday-input"
                , HA.type_ "text"
                , HA.placeholder copy.birthdayExample
                , HA.attribute "autocomplete" "bday"
                , HA.attribute "inputmode" "numeric"
                , HA.attribute "enterkeyhint" "go"
                , HA.required True
                , HA.value model.birthdayInput
                , HE.onInput EditBirthday
                , HA.attribute "aria-describedby" "birthday-hint"
                , HA.attribute "aria-invalid" (boolAttribute invalid)
                ]
                []
            , H.p [ HA.id "birthday-hint", HA.attribute "aria-live" "polite", HA.classList [ ( "is-error", invalid ) ] ]
                [ H.text (Maybe.withDefault copy.birthdayHint model.birthdayError) ]
            , H.details
                (class "meuastral-calendar"
                    :: (if editing then
                            [ HA.attribute "open" "" ]

                        else
                            []
                       )
                )
                [ H.summary [ HA.id "birthday-calendar-panel", HA.title copy.calendarLabel ]
                    [ H.span [ class "sr-only" ] [ H.text copy.calendarLabel ] ]
                , H.p [ class "meuastral-calendar-hint" ] [ H.text copy.calendarHint ]
                , BirthdayCalendar.view model.locale model.today model.selectedDate model.datePickerData |> H.map DatePickerMsg
                ]
            ]
        , div [ class "meuastral-date-form__actions" ]
            [ H.button [ HA.type_ "submit", class "meuastral-action" ] [ H.text submitLabel ]
            , if editing || model.selectedHoroscopeId /= Nothing then
                H.button [ HA.type_ "button", class "meuastral-action meuastral-action--secondary", HE.onClick CloseDatePicker ] [ H.text copy.cancelLabel ]

              else
                H.text ""
            ]
        ]


readingSections : Model -> Date -> Date -> Html Msg
readingSections model birthday today =
    let
        copy =
            Locale.copy model.locale

        ageInDays =
            Date.diff Date.Days birthday today

        areas =
            model.activeTab :: List.filter ((/=) model.activeTab) [ HoroscopeTab, AscentMasterTab, BiorhythmTab ]

        link area =
            H.a [ HA.href ("#" ++ readingId area) ]
                [ H.text
                    (case area of
                        HoroscopeTab ->
                            copy.horoscopeTitle

                        AscentMasterTab ->
                            copy.masterNav

                        BiorhythmTab ->
                            copy.biorhythmTitle
                    )
                ]

        section area =
            H.section
                [ class "meuastral-reading-section"
                , HA.attribute "aria-labelledby" (readingId area)
                ]
                (case area of
                    HoroscopeTab ->
                        [ horoscopePanel model ]

                    AscentMasterTab ->
                        [ readingTitle area copy.ascentMasterTitle
                        , AscentMasterView.content model.locale model.ascentMaster
                        , readingLink model "guide-ascended-masters-rays" copy.masterGuide
                        ]

                    BiorhythmTab ->
                        [ readingTitle area copy.biorhythmTitle
                        , BiorhythmView.content model.locale ageInDays
                        , readingLink model "guide-biorhythm-cycles" copy.cycleGuide
                        ]
                )
    in
    div [ class "meuastral-widget meuastral-widget--reading" ]
        [ div [ class "meuastral-reading-tools" ]
            [ H.button [ HA.id "birthday-toggle", HA.type_ "button", class "meuastral-date-toggle", HE.onClick ToggleDatePicker ]
                [ H.span [] [ H.text copy.birthdayTitle ]
                , H.strong [] [ H.text (LocalizedDate.input model.locale birthday) ]
                , H.span [] [ H.text (String.fromInt ageInDays ++ copy.daysSuffix) ]
                , H.span [ class "meuastral-date-toggle__action" ] [ H.text copy.changeBirthdayLabel ]
                ]
            , H.nav [ class "meuastral-reading-links", HA.attribute "aria-label" copy.readingNav ] (List.map link areas)
            ]
        , div [ class "meuastral-reading", HA.id "reading-panel" ] (List.map section areas)
        ]


readingLink : Model -> String -> String -> Html msg
readingLink model key label =
    case Dict.get key model.readingLinks of
        Just url ->
            H.a [ class "text-link", HA.href url ]
                [ H.text label
                , H.span [ HA.attribute "aria-hidden" "true" ] [ H.text "→" ]
                ]

        Nothing ->
            H.text ""


readingTitle : WidgetTab -> String -> Html Msg
readingTitle area title =
    H.h2 [ HA.id (readingId area), HA.tabindex -1 ] [ H.text title ]


readingId : WidgetTab -> String
readingId area =
    case area of
        HoroscopeTab ->
            "reading-horoscope"

        AscentMasterTab ->
            "reading-master"

        BiorhythmTab ->
            "reading-biorhythm"


horoscopePanel : Model -> Html Msg
horoscopePanel model =
    let
        copy =
            Locale.copy model.locale

        pickerOpen =
            model.isSignPickerOpen

        sign =
            selectedHoroscope model

        showReading =
            model.horoscopeStatus == HoroscopeReady && not pickerOpen
    in
    div
        (if pickerOpen then
            [ class "meuastral-horoscope", onEscape CloseSignPicker ]

         else
            [ class "meuastral-horoscope" ]
        )
        [ div [ class "meuastral-sign-summary" ]
            [ if pickerOpen then
                readingTitle HoroscopeTab copy.chooseSignLabel

              else
                div []
                    [ readingTitle HoroscopeTab copy.horoscopeTitle
                    , H.p [ class "meuastral-reading-date" ]
                        [ H.text (copy.readingDateLabel ++ " " ++ (Maybe.map (LocalizedDate.input model.locale) model.today |> Maybe.withDefault "…")) ]
                    ]
            , if pickerOpen then
                H.button [ HA.type_ "button", class "meuastral-action meuastral-action--secondary", HE.onClick CloseSignPicker ]
                    [ H.text copy.backLabel ]

              else
                H.button [ HA.type_ "button", HA.id "choose-sign", class "meuastral-action meuastral-action--secondary", HE.onClick ChooseSign ]
                    [ H.text copy.changeSignLabel ]
            ]
        , HoroscopeView.content SelectHoroscopeId
            (horoscopeStatusMessage copy model.horoscopeStatus)
            pickerOpen
            sign
            model.horoscopes
        , if showReading && Locale.toQueryParam model.locale == "en-US" then
            H.p [ class "meuastral-horoscope__attribution" ]
                [ H.a
                    [ HA.href "https://zodiactimeline.com" ]
                    [ H.text "Horoscopes by Zodiac Timeline" ]
                ]

          else
            H.text ""
        , if model.isManualSign && model.selectedDate /= Nothing && not pickerOpen && model.selectedHoroscopeId /= horoscopeIdForDate model.selectedDate then
            H.p [ class "meuastral-sign-hint" ] [ H.text copy.manualSignLabel ]

          else
            H.text ""
        , if showReading then
            readingLink model ("horoscope-" ++ sign.id) (copy.aboutSign ++ sign.name)

          else
            H.text ""
        , if model.horoscopeStatus == HoroscopeUnavailable || model.horoscopeStatus == RetryingHoroscope then
            H.button [ HA.type_ "button", class "meuastral-action", HE.onClick RetryHoroscope, HA.disabled (model.horoscopeStatus == RetryingHoroscope) ] [ H.text copy.retryLabel ]

          else
            H.text ""
        ]


boolAttribute : Bool -> String
boolAttribute value =
    if value then
        "true"

    else
        "false"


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
