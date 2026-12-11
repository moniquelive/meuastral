module Locale exposing (Copy, Locale, copy, fromString, toQueryParam)


type Locale
    = PtBR
    | EnUS


type alias Copy =
    { birthdayTitle : String
    , updateReadingLabel : String
    , changeSignLabel : String
    , manualSignLabel : String
    , birthdaySignLabel : String
    , masterBirthdayLabel : String
    , cycleBirthdayLabel : String
    , cycleScaleHint : String
    , cycleBelow : String
    , cycleAbove : String
    , cycleMiddle : String
    , changeBirthdayLabel : String
    , rayLabel : String
    , chooseDateAction : String
    , calendarLabel : String
    , cycleChartHint : String
    , chooseBirthdayLabel : String
    , birthdayHint : String
    , birthdayInputFormat : String
    , monthLabel : String
    , yearLabel : String
    , previousMonthLabel : String
    , nextMonthLabel : String
    , birthdayInputLabel : String
    , applyBirthdayLabel : String
    , cancelLabel : String
    , invalidBirthday : String
    , calendarHint : String
    , retryLabel : String
    , chooseSignLabel : String
    , homeSignLabel : String
    , homeSignHint : String
    , alternative : String
    , fullReadingTitle : String
    , fullReadingIncludes : String
    , fullReadingAction : String
    , birthdayExample : String
    , readingDateLabel : String
    , birthdayRequired : String
    , bornOnPrefix : String
    , daysMiddle : String
    , daysSuffix : String
    , horoscopeTitle : String
    , horoscopeLoading : String
    , horoscopeUnavailable : String
    , ascentMasterTitle : String
    , archangelPrefix : String
    , biorhythmTitle : String
    , biorhythmPhysical : String
    , biorhythmPhysicalTooltip : String
    , biorhythmEmotional : String
    , biorhythmEmotionalTooltip : String
    , biorhythmIntellectual : String
    , biorhythmIntellectualTooltip : String
    }


fromString : String -> Locale
fromString value =
    let
        normalized =
            String.toLower (String.trim value)
    in
    if normalized == "en" || String.startsWith "en-" normalized then
        EnUS

    else
        PtBR


toQueryParam : Locale -> String
toQueryParam locale =
    case locale of
        PtBR ->
            "pt-BR"

        EnUS ->
            "en-US"


copy : Locale -> Copy
copy locale =
    case locale of
        PtBR ->
            { birthdayTitle = "Data de nascimento"
            , updateReadingLabel = "Atualizar leitura"
            , changeSignLabel = "Trocar signo"
            , manualSignLabel = "Signo escolhido por você"
            , birthdaySignLabel = "Signo da data de nascimento"
            , masterBirthdayLabel = "Informar nascimento para ver meu mestre"
            , cycleBirthdayLabel = "Informar nascimento para calcular biorritmo"
            , cycleScaleHint = "A escala simbólica vai de −100% a +100%. Zero é o ponto médio do ciclo."
            , cycleBelow = "Abaixo do ponto médio hoje."
            , cycleAbove = "Acima do ponto médio hoje."
            , cycleMiddle = "No ponto médio hoje."
            , changeBirthdayLabel = "Alterar data de nascimento"
            , rayLabel = "Raio"
            , chooseDateAction = "Escolher data"
            , calendarLabel = "Escolher no calendário"
            , cycleChartHint = "As curvas mostram os últimos 30 dias; os valores são de hoje."
            , chooseBirthdayLabel = "Escolha sua data"
            , birthdayHint = "Sua data fica apenas neste dispositivo."
            , birthdayInputFormat = "dd/mm/aaaa"
            , monthLabel = "Mês"
            , yearLabel = "Ano"
            , previousMonthLabel = "Mês anterior"
            , nextMonthLabel = "Próximo mês"
            , birthdayInputLabel = "Data de nascimento"
            , applyBirthdayLabel = "Ver minha leitura"
            , cancelLabel = "Cancelar"
            , invalidBirthday = "Use dd/mm/aaaa com uma data válida até hoje."
            , calendarHint = "Escolha o mês e o ano, depois selecione o dia."
            , retryLabel = "Tentar novamente"
            , chooseSignLabel = "Escolher meu signo"
            , homeSignLabel = "Escolher signo"
            , homeSignHint = "Horóscopo · Sem data"
            , alternative = "ou"
            , fullReadingTitle = "Leitura completa"
            , fullReadingIncludes = "Horóscopo, mestre e biorritmo"
            , fullReadingAction = "Ver leitura completa"
            , birthdayExample = "Ex. 25/12/1990"
            , readingDateLabel = "Leitura de"
            , birthdayRequired = "Escolha sua data de nascimento para descobrir esta leitura."
            , bornOnPrefix = "As pessoas nascidas em "
            , daysMiddle = " possuem mais ou menos "
            , daysSuffix = " dias de vida."
            , horoscopeTitle = "Horóscopo"
            , horoscopeLoading = "Carregando horóscopo diário..."
            , horoscopeUnavailable = "O horóscopo diário não está disponível agora. Tente novamente em instantes."
            , ascentMasterTitle = "Mestre ascensionado"
            , archangelPrefix = "Arcanjo "
            , biorhythmTitle = "Biorritmo"
            , biorhythmPhysical = "Físico"
            , biorhythmPhysicalTooltip = "Indica energia vital, disposição e ritmos do corpo."
            , biorhythmEmotional = "Emocional"
            , biorhythmEmotionalTooltip = "Indica sensibilidade, humor e equilíbrio afetivo."
            , biorhythmIntellectual = "Intelectual"
            , biorhythmIntellectualTooltip = "Indica clareza mental, foco e raciocínio."
            }

        EnUS ->
            { birthdayTitle = "Birth date"
            , updateReadingLabel = "Update reading"
            , changeSignLabel = "Change sign"
            , manualSignLabel = "Sign chosen by you"
            , birthdaySignLabel = "Sign from your birth date"
            , masterBirthdayLabel = "Enter birth date to find my master"
            , cycleBirthdayLabel = "Enter birth date to calculate biorhythm"
            , cycleScaleHint = "The symbolic scale runs from −100% to +100%. Zero is the midpoint of the cycle."
            , cycleBelow = "Below the midpoint today."
            , cycleAbove = "Above the midpoint today."
            , cycleMiddle = "At the midpoint today."
            , changeBirthdayLabel = "Change birth date"
            , rayLabel = "Ray"
            , chooseDateAction = "Choose date"
            , calendarLabel = "Choose on the calendar"
            , cycleChartHint = "Curves show the last 30 days; values are for today."
            , chooseBirthdayLabel = "Choose your birth date"
            , birthdayHint = "Your date stays on this device."
            , birthdayInputFormat = "mm/dd/yyyy"
            , monthLabel = "Month"
            , yearLabel = "Year"
            , previousMonthLabel = "Previous month"
            , nextMonthLabel = "Next month"
            , birthdayInputLabel = "Birth date"
            , applyBirthdayLabel = "View my reading"
            , cancelLabel = "Cancel"
            , invalidBirthday = "Use mm/dd/yyyy with a valid date on or before today."
            , calendarHint = "Choose the month and year, then select the day."
            , retryLabel = "Try again"
            , chooseSignLabel = "Choose my sign"
            , homeSignLabel = "Choose a sign"
            , homeSignHint = "Horoscope · No birth date"
            , alternative = "or"
            , fullReadingTitle = "Full reading"
            , fullReadingIncludes = "Horoscope, master and biorhythm"
            , fullReadingAction = "View full reading"
            , birthdayExample = "e.g. 12/25/1990"
            , readingDateLabel = "Reading for"
            , birthdayRequired = "Choose your birth date to discover this reading."
            , bornOnPrefix = "People born on "
            , daysMiddle = " have about "
            , daysSuffix = " days of life."
            , horoscopeTitle = "Horoscope"
            , horoscopeLoading = "Loading daily horoscope..."
            , horoscopeUnavailable = "The daily horoscope is unavailable right now. Please try again shortly."
            , ascentMasterTitle = "Ascended Master"
            , archangelPrefix = "Archangel "
            , biorhythmTitle = "Biorhythm"
            , biorhythmPhysical = "Physical"
            , biorhythmPhysicalTooltip = "Shows physical energy, vitality, and body rhythms."
            , biorhythmEmotional = "Emotional"
            , biorhythmEmotionalTooltip = "Shows sensitivity, mood, and emotional balance."
            , biorhythmIntellectual = "Intellectual"
            , biorhythmIntellectualTooltip = "Shows mental clarity, focus, and reasoning."
            }
