module BirthdayCalendar exposing (view)

import Date exposing (Date)
import DatePicker
import DatePickerProps
import Html as H exposing (Html)
import Html.Attributes as HA
import Html.Events as HE
import Locale
import Time exposing (Month(..), Weekday(..))


view : Locale.Locale -> Maybe Date -> Maybe Date -> DatePicker.Model -> Html DatePicker.Msg
view locale today selectedBirthday model =
    case model.indexDate of
        Nothing ->
            H.text ""

        Just indexDate ->
            let
                copy =
                    Locale.copy locale

                props =
                    DatePickerProps.pickerProps locale today

                months =
                    [ Jan, Feb, Mar, Apr, May, Jun, Jul, Aug, Sep, Oct, Nov, Dec ]

                monthOption month =
                    let
                        date =
                            Date.fromCalendarDate (Date.year indexDate) month 1
                    in
                    H.option
                        [ HA.value (Date.toIsoString date)
                        , HA.selected (month == Date.month indexDate)
                        , HA.disabled (not (props.canSelectMonth (Date.year indexDate) month))
                        ]
                        [ H.text (props.monthDisplay month) ]

                yearOption year =
                    H.option [ HA.value (String.fromInt year), HA.selected (year == Date.year indexDate) ]
                        [ H.text (String.fromInt year) ]

                changeMonth value =
                    Date.fromIsoString value
                        |> Result.map DatePicker.NextMonth
                        |> Result.withDefault DatePicker.NoOp

                changeYear value =
                    String.toInt value
                        |> Maybe.map (\year -> DatePicker.NextMonth (Date.fromCalendarDate year (Date.month indexDate) 1))
                        |> Maybe.withDefault DatePicker.NoOp

                moveMonth offset label =
                    let
                        date =
                            Date.add Date.Months offset indexDate
                    in
                    H.button
                        [ HA.type_ "button"
                        , HA.attribute "aria-label" label
                        , HA.disabled (not (props.canSelectMonth (Date.year date) (Date.month date)))
                        , HE.onClick (DatePicker.NextMonth date)
                        ]
                        [ H.text
                            (if offset < 0 then
                                "‹"

                             else
                                "›"
                            )
                        ]

                day ( number, date ) =
                    if number == 0 then
                        H.span [] []

                    else
                        H.button
                            [ HA.type_ "button"
                            , HA.disabled (not (props.canSelectDate date))
                            , HA.attribute "aria-label" (props.selectedDateDisplay (Just date) date ++ " " ++ String.fromInt (Date.year date))
                            , HA.attribute "aria-pressed"
                                (if selectedBirthday == Just date then
                                    "true"

                                 else
                                    "false"
                                )
                            , HE.onClick (DatePicker.DateSelected date (Maybe.withDefault indexDate selectedBirthday))
                            ]
                            [ H.text (String.fromInt number) ]
            in
            H.div [ HA.class "birthday-calendar" ]
                [ H.div [ HA.class "birthday-calendar__navigation" ]
                    [ moveMonth -1 copy.previousMonthLabel
                    , H.label []
                        [ H.span [] [ H.text copy.monthLabel ]
                        , H.select [ HE.onInput changeMonth ] (List.map monthOption months)
                        ]
                    , H.label []
                        [ H.span [] [ H.text copy.yearLabel ]
                        , H.select [ HE.onInput changeYear ]
                            (model.yearList
                                |> Maybe.withDefault [ Date.year indexDate ]
                                |> List.filter (\year -> year > 0 && props.canSelectYear year)
                                |> List.map yearOption
                            )
                        ]
                    , moveMonth 1 copy.nextMonthLabel
                    ]
                , H.div [ HA.class "birthday-calendar__days" ]
                    (List.map (\weekday -> H.span [] [ H.text (props.daySymbol weekday) ]) [ Sun, Mon, Tue, Wed, Thu, Fri, Sat ]
                        ++ List.map day (Maybe.withDefault [] model.currentMonthMap)
                    )
                ]
