module Locale exposing (Copy, Locale, copy, fromString, toQueryParam)


type Locale
    = PtBR
    | EnUS


type alias Copy =
    { birthdayTitle : String
    , updateReadingLabel : String
    , changeSignLabel : String
    , aboutSign : String
    , masterGuide : String
    , cycleGuide : String
    , manualSignLabel : String
    , readingNav : String
    , masterNav : String
    , masterAction : String
    , cycleAction : String
    , cycleScaleHint : String
    , cycleBelow : String
    , cycleAbove : String
    , cycleMiddle : String
    , changeBirthdayLabel : String
    , rayLabel : String
    , calendarLabel : String
    , cycleChartHint : String
    , cycleStart : String
    , cycleToday : String
    , birthdayHint : String
    , birthdayInputFormat : String
    , monthLabel : String
    , yearLabel : String
    , previousMonthLabel : String
    , nextMonthLabel : String
    , applyBirthdayLabel : String
    , cancelLabel : String
    , invalidBirthday : String
    , futureBirthday : String
    , calendarHint : String
    , retryLabel : String
    , backLabel : String
    , chooseSignLabel : String
    , homeSignLabel : String
    , homeSignHint : String
    , alternative : String
    , fullReadingTitle : String
    , fullReadingIncludes : String
    , fullReadingAction : String
    , birthdayExample : String
    , readingLoading : String
    , readingDateLabel : String
    , birthdayRequired : String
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
            , aboutSign = "Conheça o signo de "
            , masterGuide = "Entenda os mestres e os raios"
            , cycleGuide = "Como interpretar seu biorritmo"
            , manualSignLabel = "Você escolheu este signo. O mestre e o biorritmo continuam usando sua data de nascimento."
            , readingNav = "Seções da leitura"
            , masterNav = "Mestre"
            , masterAction = "Descobrir meu mestre"
            , cycleAction = "Calcular biorritmo"
            , cycleScaleHint = "A escala simbólica vai de −100% a +100%. Zero é o ponto médio do ciclo."
            , cycleBelow = "Abaixo do ponto médio hoje."
            , cycleAbove = "Acima do ponto médio hoje."
            , cycleMiddle = "No ponto médio hoje."
            , changeBirthdayLabel = "Alterar data"
            , rayLabel = "Raio"
            , calendarLabel = "Escolher no calendário"
            , cycleChartHint = "Cada curva mostra os últimos 30 dias. O ponto marca o valor de hoje."
            , cycleStart = "Há 30 dias: "
            , cycleToday = "Hoje: "
            , birthdayHint = "Sua data fica apenas neste dispositivo."
            , birthdayInputFormat = "dd/mm/aaaa"
            , monthLabel = "Mês"
            , yearLabel = "Ano"
            , previousMonthLabel = "Mês anterior"
            , nextMonthLabel = "Próximo mês"
            , applyBirthdayLabel = "Ver minha leitura"
            , cancelLabel = "Cancelar"
            , invalidBirthday = "Confira o dia, o mês e o ano. Exemplo: 25/12/1990."
            , futureBirthday = "Escolha a data de hoje ou uma data anterior."
            , calendarHint = "Selecione o dia para confirmar a data."
            , retryLabel = "Tentar novamente"
            , backLabel = "Voltar"
            , chooseSignLabel = "Escolha seu signo"
            , homeSignLabel = "Horóscopo por signo"
            , homeSignHint = "Sem data de nascimento"
            , alternative = "ou"
            , fullReadingTitle = "Leitura completa"
            , fullReadingIncludes = "Horóscopo, mestre ascensionado e biorritmo"
            , fullReadingAction = "Ver leitura completa"
            , birthdayExample = "Ex.: 25/12/1990"
            , readingLoading = "Preparando sua leitura…"
            , readingDateLabel = "Leitura de"
            , birthdayRequired = "Informe sua data de nascimento para ver também seu mestre e seu biorritmo."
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
            , aboutSign = "More about "
            , masterGuide = "Understanding ascended masters and rays"
            , cycleGuide = "How to read your biorhythm"
            , manualSignLabel = "You chose this sign. Your master and biorhythm still use your birth date."
            , readingNav = "Reading sections"
            , masterNav = "Master"
            , masterAction = "Find my master"
            , cycleAction = "Calculate my biorhythm"
            , cycleScaleHint = "The symbolic scale runs from −100% to +100%. Zero is the midpoint of the cycle."
            , cycleBelow = "Below the midpoint today."
            , cycleAbove = "Above the midpoint today."
            , cycleMiddle = "At the midpoint today."
            , changeBirthdayLabel = "Change birth date"
            , rayLabel = "Ray"
            , calendarLabel = "Choose on the calendar"
            , cycleChartHint = "Each curve shows the last 30 days. The dot marks today’s value."
            , cycleStart = "30 days ago: "
            , cycleToday = "Today: "
            , birthdayHint = "Your date stays on this device."
            , birthdayInputFormat = "mm/dd/yyyy"
            , monthLabel = "Month"
            , yearLabel = "Year"
            , previousMonthLabel = "Previous month"
            , nextMonthLabel = "Next month"
            , applyBirthdayLabel = "View my reading"
            , cancelLabel = "Cancel"
            , invalidBirthday = "Check the month, day and year. Example: 12/25/1990."
            , futureBirthday = "Choose today’s date or an earlier one."
            , calendarHint = "Select a day to confirm your birth date."
            , retryLabel = "Try again"
            , backLabel = "Back"
            , chooseSignLabel = "Choose your sign"
            , homeSignLabel = "Horoscope by sign"
            , homeSignHint = "No birth date needed"
            , alternative = "or"
            , fullReadingTitle = "Full reading"
            , fullReadingIncludes = "Horoscope, ascended master and biorhythm"
            , fullReadingAction = "View full reading"
            , birthdayExample = "e.g. 12/25/1990"
            , readingLoading = "Preparing your reading…"
            , readingDateLabel = "Reading for"
            , birthdayRequired = "Enter your birth date to see your master and biorhythm too."
            , daysSuffix = " days since birth."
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
