port module Ports exposing (storeDoB, storeReading)


port storeDoB : String -> Cmd msg


port storeReading : { tab : String, sign : Maybe String, birthday : Maybe String } -> Cmd msg
