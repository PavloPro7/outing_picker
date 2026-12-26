import '../domain/account.dart';
import '../domain/outing.dart';
import '../domain/services.dart';
import 'app_strings.dart';

class AppStringsDe extends AppStrings {
  const AppStringsDe();

  @override
  String get languageCode => 'de';

  @override
  String get appName => 'Outing Picker';

  @override
  String money(int eur) => '$eur €';

  @override
  String get free => 'Kostenlos';

  @override
  String forPeople(int people) => switch (people) {
    1 => 'für dich',
    2 => 'für zwei',
    _ => 'für $people Personen',
  };

  @override
  Map<String, String> get questionTexts => const {
    'interest': 'Was reizt dich an einem freien Tag?',
    'energy': 'Wie viel Energie darf ein Ausflug kosten?',
    'novelty': 'Neu oder vertraut?',
    'crowds': 'Wie stehst du zu Menschenmengen?',
    'company': 'Mit wem bist du meistens unterwegs?',
    'food': 'Was ist dir beim Essen wichtig?',
    'transport': 'Wie bist du unterwegs?',
    'dealbreaker': 'Was verdirbt dir einen Ausflug?',
  };

  @override
  Map<String, String> get optionTexts => const {
    'interest.games_tech': 'Games und Technik',
    'interest.sport_action': 'Sport und Action',
    'interest.food_drinks': 'Essen und Trinken',
    'interest.nature_quiet': 'Natur und Ruhe',
    'interest.culture_history': 'Kultur und Geschichte',
    'interest.music_nightlife': 'Musik und Nachtleben',
    'interest.making_things': 'Selbermachen',
    'interest.markets_shopping': 'Märkte und Shopping',
    'energy.easy': 'Entspannt',
    'energy.balanced': 'Ausgewogen',
    'energy.full_power': 'Volle Power',
    'novelty.surprise_me': 'Überrasch mich',
    'novelty.mix': 'Eine Mischung',
    'novelty.known_safe': 'Bekannt und sicher',
    'crowds.love_buzz': 'Ich mag Trubel',
    'crowds.dont_mind': 'Ist mir egal',
    'crowds.avoid': 'Ich meide sie',
    'company.alone': 'Allein',
    'company.partner': 'Mit Partner:in',
    'company.friends': 'Mit Freunden',
    'company.family': 'Familie mit Kindern',
    'food.cheap_good': 'Günstig und gut',
    'food.special_places': 'Besondere Orte',
    'food.dont_care': 'Nicht so wichtig',
    'transport.on_foot': 'Zu Fuß',
    'transport.public_transport': 'Bus und Bahn',
    'transport.car': 'Mit dem Auto',
    'transport.bike_scooter': 'Rad oder Roller',
    'dealbreaker.queues': 'Warteschlangen',
    'dealbreaker.loud_places': 'Laute Orte',
    'dealbreaker.long_walks': 'Lange Fußwege',
    'dealbreaker.museums': 'Museen',
    'dealbreaker.clubs': 'Clubs',
  };

  @override
  Map<String, String> get shortTexts => const {
    'interest.games_tech': 'Games und Technik',
    'interest.sport_action': 'Sport und Action',
    'interest.food_drinks': 'Essen und Trinken',
    'interest.nature_quiet': 'Natur und Ruhe',
    'interest.culture_history': 'Kultur und Geschichte',
    'interest.music_nightlife': 'Musik und Nachtleben',
    'interest.making_things': 'Selbermachen',
    'interest.markets_shopping': 'Märkte und Shopping',
    'energy.easy': 'entspannte Tage',
    'energy.full_power': 'volle Power',
    'novelty.surprise_me': 'Neues',
    'crowds.avoid': 'wenig Trubel',
    'dealbreaker.queues': 'Warteschlangen',
    'dealbreaker.loud_places': 'laute Orte',
    'dealbreaker.long_walks': 'lange Fußwege',
    'dealbreaker.museums': 'Museen',
    'dealbreaker.clubs': 'Clubs',
  };

  @override
  Map<String, String> get sentenceTexts => const {
    'energy.easy': 'Du magst entspannte Ausflüge.',
    'energy.balanced': 'Du magst es ausgewogen: etwas Action, etwas Ruhe.',
    'energy.full_power': 'Du willst Ausflüge mit voller Power.',
    'novelty.surprise_me': 'Du willst mit Neuem überrascht werden.',
    'novelty.mix': 'Du magst eine Mischung aus Neuem und Vertrautem.',
    'novelty.known_safe': 'Du bevorzugst Orte, die sich bewährt haben.',
    'crowds.love_buzz': 'Du magst Orte, an denen viel los ist.',
    'crowds.dont_mind': 'Menschenmengen stören dich nicht.',
    'crowds.avoid': 'Du meidest volle Orte.',
    'company.alone': 'Du bist meistens allein unterwegs.',
    'company.partner': 'Du bist meistens mit Partner:in unterwegs.',
    'company.friends': 'Du bist meistens mit Freunden unterwegs.',
    'company.family': 'Du bist meistens als Familie mit Kindern unterwegs.',
    'food.cheap_good': 'Essen soll günstig und gut sein.',
    'food.special_places': 'Beim Essen magst du besondere Orte.',
    'food.dont_care': 'Essen ist für dich nicht der Kern des Ausflugs.',
    'transport.on_foot': 'Du bist zu Fuß unterwegs.',
    'transport.public_transport': 'Du bist mit Bus und Bahn unterwegs.',
    'transport.car': 'Du bist mit dem Auto unterwegs.',
    'transport.bike_scooter': 'Du bist mit Rad oder Roller unterwegs.',
  };

  @override
  String get demoBanner => 'Demodaten: echte Orte, Beispielpreise.';
  @override
  String get save => 'Speichern';
  @override
  String get cancel => 'Abbrechen';
  @override
  String get retry => 'Erneut versuchen';
  @override
  String get undo => 'Rückgängig';
  @override
  String get saveFailed => 'Speichern fehlgeschlagen. Versuch es noch einmal.';
  @override
  String get loadFailedTitle => 'Deine Daten konnten nicht geladen werden';
  @override
  String get linkFailed => 'Der Link konnte nicht geöffnet werden.';

  @override
  String get welcomeTitle => 'Drei Ausflüge, für dich ausgesucht.';
  @override
  String get welcomeBody =>
      'Für deinen Tag und dein Budget. Dauert etwa eine Minute. '
      'Ohne Anmeldung.';
  @override
  String get welcomeStepQuiz => 'Beantworte ein paar kurze Fragen zu dir.';
  @override
  String get welcomeStepPicks =>
      'Du bekommst drei Pläne mit echten Orten, Begründung und Preisspanne.';
  @override
  String get welcomeStepWheel => 'Unentschlossen? Dann entscheidet das Rad.';
  @override
  String get welcomeStart => "Los geht's";

  @override
  String quizProgress(int number, int total) => 'Frage $number von $total';
  @override
  String get quizSkip => 'Überspringen';
  @override
  String get quizContinue => 'Weiter';
  @override
  String get quizPickAll => 'Wähle alles, was passt.';

  @override
  String get requestHeadline => 'Wie soll dein Tag aussehen?';
  @override
  String get requestCity => 'Stadt';
  @override
  String get requestCityHint => 'Stadt eingeben';
  @override
  String get requestCityMissing => 'Gib zuerst eine Stadt ein.';
  @override
  String get requestCityDemoHint => 'Die Demo kennt nur Köln.';
  @override
  String get requestDay => 'Tag';
  @override
  String get dayToday => 'Heute';
  @override
  String get dayWeekend => 'Dieses Wochenende';
  @override
  String get dayPick => 'Datum wählen';
  @override
  String get requestBudget => 'Budget für alle';
  @override
  String get requestBudgetOther => 'Anderer Betrag';
  @override
  String get requestBudgetField => 'Budget in Euro';
  @override
  String get requestBudgetMissing => 'Gib zuerst ein Budget ein.';
  @override
  String get requestWho => 'Wer kommt mit?';
  @override
  String party(Party party) => switch (party) {
    Party.alone => 'Nur ich',
    Party.partner => 'Zu zweit',
    Party.friends => 'Freunde',
    Party.family => 'Familie',
  };
  @override
  String people(int count) => count == 1 ? '1 Person' : '$count Personen';
  @override
  String get requestStops => 'Stationen';
  @override
  String stopsHint(int stops) => switch (stops) {
    1 => 'Nur das Hauptprogramm',
    2 => 'Hauptprogramm und Essen',
    _ => 'Hauptprogramm, Essen und etwas dazwischen',
  };
  @override
  String get requestSubmit => 'Meine drei Tipps zeigen';
  @override
  String checkinDueTitle(String title) => 'Wie war „$title“?';
  @override
  String get checkinDueAction => 'In 10 Sekunden erzählen';
  @override
  String get upcomingTitle => 'Dein Plan';
  @override
  String get upcomingAction => 'Plan öffnen';
  @override
  String get demoSkipDay => 'Demo: zum Tag danach springen';
  @override
  String get openProfile => 'Dein Profil';
  @override
  String get openSettings => 'Einstellungen';

  @override
  String get loadingTitle => 'Ich suche für dich aus …';
  @override
  String get loadingProfile => 'Dein Profil lesen';
  @override
  String get loadingPlaces => 'Orte finden';
  @override
  String get loadingBudget => 'Budget prüfen';

  @override
  String get picksTitle => 'Deine drei Tipps';
  @override
  String picksSubtitle(String city, String day, int budgetEur) =>
      '$city · $day · bis ${money(budgetEur)}';
  @override
  String get badgeSafe => 'Sichere Wahl';
  @override
  String get badgeSurprise => 'Überraschungs-Tipp';
  @override
  String get whyTitle => 'Warum das zu dir passt';
  @override
  String becauseYouSaid(List<String> answers) =>
      'Weil du gesagt hast: ${list(answers)}.';
  @override
  String get outsideUsual => 'Mal etwas anderes:';
  @override
  String get noAnswersYet =>
      'Noch keine Antworten von dir – deshalb ein allgemeiner Tipp.';
  @override
  String priceForParty(int minEur, int maxEur, int people) =>
      maxEur == 0 ? free : 'Etwa ${range(minEur, maxEur)} ${forPeople(people)}';
  @override
  String get fitsBudget => 'Passt laut Schätzung ins Budget';
  @override
  String get overBudget => 'Könnte dein Budget überschreiten';
  @override
  String get estimateNote => 'Preise sind Schätzungen.';
  @override
  String setting(Setting setting) => switch (setting) {
    Setting.indoor => 'Drinnen',
    Setting.outdoor => 'Draußen',
    Setting.mixed => 'Drinnen und draußen',
  };
  @override
  String stopKind(StopKind kind) => switch (kind) {
    StopKind.activity => 'Hauptprogramm',
    StopKind.food => 'Essen',
    StopKind.between => 'Zwischendurch',
  };
  @override
  String get bookAhead => 'Vorab buchen';
  @override
  String get choose => 'Auswählen';
  @override
  String get notForMe => 'Nichts für mich';
  @override
  String get spinOffer => 'Unentschlossen? Dreh das Rad';
  @override
  String get rejectTitle => 'Was passt nicht?';
  @override
  String rejectReason(RejectReason reason) => switch (reason) {
    RejectReason.tooExpensive => 'Zu teuer',
    RejectReason.notMyThing => 'Nicht mein Ding',
    RejectReason.beenThere => 'War ich schon',
    RejectReason.tooFar => 'Zu weit',
  };
  @override
  String get newPicksLoading => 'Ich suche drei neue Tipps …';
  @override
  String get followUpIntro =>
      'Erst eine Frage, damit die nächsten Tipps besser passen.';
  @override
  String emptyTitle(PicksEmptyReason reason, String city) => switch (reason) {
    PicksEmptyReason.unknownCity => 'Die Demo kennt $city noch nicht',
    PicksEmptyReason.budgetTooLow => 'Nichts passt in dieses Budget',
    PicksEmptyReason.tooLate => 'Zu spät für diesen Tag',
    PicksEmptyReason.nothingLeft => 'Du hast alles gesehen, was ich habe',
  };
  @override
  String emptyBody(PicksEmptyReason reason) => switch (reason) {
    PicksEmptyReason.unknownCity =>
      'Die Demodaten decken nur Köln ab. Probier Köln, um Tipps zu sehen.',
    PicksEmptyReason.budgetTooLow =>
      'Versuch ein höheres Budget oder weniger Stationen.',
    PicksEmptyReason.tooLate =>
      'Alle Pläne, die ich für diesen Tag habe, hätten schon begonnen. '
          'Wähl einen späteren Tag.',
    PicksEmptyReason.nothingLeft =>
      'Ändere Tag, Budget oder Stationen, um neue Tipps zu bekommen.',
  };
  @override
  String get emptyUseDemoCity => 'Köln nehmen';
  @override
  String get emptyChangeRequest => 'Anfrage ändern';
  @override
  String get failedTitle => 'Das hat nicht geklappt';
  @override
  String get failedBody =>
      'Die Tipps konnten nicht geladen werden. Deine Anfrage ist noch da.';
  @override
  String get sourceLabel => 'Quelle';
  @override
  String get demoCredit => 'Demodaten: echte Orte, Beispielpreise';

  @override
  String get wheelTitle => 'Lass das Rad entscheiden';
  @override
  String get wheelFair => 'Jeder Tipp hat die gleiche Chance.';
  @override
  String get wheelSpin => 'Drehen';
  @override
  String wheelResult(String title) => 'Das Rad sagt: $title';
  @override
  String get wheelAgain => 'Noch einmal drehen';

  @override
  String get planTitle => 'Dein Plan';
  @override
  String get planBudget => 'Budget';
  @override
  String planBudgetLine(int minEur, int maxEur, int capEur) =>
      '${range(minEur, maxEur)} von deinen ${money(capEur)}';
  @override
  String planOpenSite(String place) => 'Website von $place öffnen';
  @override
  String get planWebsite => 'Website';
  @override
  String get planMaps => 'In Maps öffnen';
  @override
  String get planShare => 'Plan kopieren';
  @override
  String get planShared => 'Plan kopiert.';
  @override
  String planText({
    required String day,
    required String title,
    required List<String> stops,
    required int minEur,
    required int maxEur,
    required int people,
  }) =>
      '$title, $day\n${stops.join('\n')}\n'
      '${priceForParty(minEur, maxEur, people)} (Schätzung)';
  @override
  String get planByWheel => 'Vom Rad gewählt';
  @override
  String get planCheckHours =>
      'Zeiten sind Vorschläge. Prüf Öffnungszeiten und Preise auf der '
      'Website des Ortes.';
  @override
  String get planAfter => 'Am Tag danach frage ich, wie es war.';
  @override
  String get planDone => 'Fertig';
  @override
  String weatherTypical(WeatherOutlook outlook) =>
      'Typisch für die Jahreszeit: ${outlook.lowC} bis ${outlook.highC} °C. '
      'Keine Vorhersage.';
  @override
  String get weatherDressWarm =>
      'Ein Teil des Plans ist draußen: zieh dich warm an.';

  @override
  String get checkinTitle => "Wie war's?";
  @override
  String checkinQuestion(String title) => 'Hast du „$title“ gemacht?';
  @override
  String get checkinYes => 'Ja';
  @override
  String get checkinNo => 'Nein, diesmal nicht';
  @override
  String get checkinRating => 'Wie gut war es?';
  @override
  String stars(int count) => '$count von 5';
  @override
  String get checkinSpent => 'Was hat es insgesamt gekostet? (optional)';
  @override
  String get checkinNotGone => 'Was kam dazwischen?';
  @override
  String notGoneReason(NotGoneReason reason) => switch (reason) {
    NotGoneReason.noTime => 'Keine Zeit',
    NotGoneReason.weather => 'Wetter',
    NotGoneReason.companyCancelled => 'Die anderen haben abgesagt',
    NotGoneReason.bookingFailed => 'Buchung hat nicht geklappt',
    NotGoneReason.changedMind => 'Anders überlegt',
  };
  @override
  String get checkinOneMore => 'Noch eine Frage, wenn du magst';
  @override
  String get checkinThanksWent => 'Danke. Dein Profil ist aktualisiert.';
  @override
  String get checkinMoreLikeThis => 'Notiert: mehr davon.';
  @override
  String get checkinLessLikeThis => 'Notiert: weniger davon.';
  @override
  String get checkinThanksNot => 'Kein Problem. Beim nächsten Mal.';
  @override
  String get checkinNext => 'Die nächsten drei Tipps';

  @override
  String get profileTitle => 'Dein Profil';
  @override
  String get profileIntro =>
      'Das glaube ich über dich. Ändere, was nicht stimmt.';
  @override
  String get profileEmpty => 'Ich weiß noch nichts über dich.';
  @override
  String get profileStartQuiz => 'Ein paar Fragen beantworten';
  @override
  String profileInterests(List<String> interests) =>
      'An einem freien Tag reizt dich: ${list(interests)}.';
  @override
  String profileDealbreakers(List<String> items) =>
      'Das verdirbt dir einen Ausflug: ${list(items)}.';
  @override
  String get profilePriceSensitive =>
      'Einige Tipps waren dir zu teuer – ich bleibe unter deinem Budget.';
  @override
  String get profileNearOnly => 'Du willst in der Stadt nicht weit fahren.';
  @override
  String profileBeenThere(List<String> places) =>
      'Hier warst du schon: ${list(places)}.';
  @override
  String get profileEdit => 'Bearbeiten';
  @override
  String get profileRemove => 'Entfernen';
  @override
  String get profileRemoved => 'Entfernt.';
  @override
  String get profileEdited => 'Von dir bearbeitet';
  @override
  String get profileAdd => 'Etwas über mich hinzufügen';
  @override
  String get profileNoteHint => 'Zum Beispiel: Ich liebe alles mit Aussicht.';
  @override
  String profileMore(int count) => count == 1
      ? '1 weitere Frage macht die Tipps besser'
      : '$count weitere Fragen machen die Tipps besser';
  @override
  String get profileAnswerNow => 'Jetzt beantworten';
  @override
  String get profileDemoNote =>
      'Demo: Die Tipps nutzen nur deine Quiz-Antworten. Eigene Sätze stehen '
      'hier, ändern die Tipps aber noch nicht.';

  @override
  String get settingsTitle => 'Einstellungen';
  @override
  String get settingsLanguage => 'Sprache';
  @override
  String get languageSystem => 'Wie das Gerät';
  @override
  String get settingsAccount => 'Konto';
  @override
  String get accountGuestBody =>
      'Melde dich an, damit dein Profil bleibt, wenn du dein Handy wechselst '
      'oder zurücksetzt. Die App funktioniert auch ohne Anmeldung.';
  @override
  String continueWith(SignInProvider provider) => switch (provider) {
    SignInProvider.google => 'Weiter mit Google',
    SignInProvider.apple => 'Weiter mit Apple',
  };
  @override
  String accountSignedIn(SignInProvider provider, String? email) {
    final name = switch (provider) {
      SignInProvider.google => 'Google',
      SignInProvider.apple => 'Apple',
    };
    return email == null
        ? 'Angemeldet mit $name.'
        : 'Angemeldet mit $name als $email.';
  }

  @override
  String get accountSignedInBody =>
      'Dein Profil ist in deinem Konto gespeichert. Melde dich auf einem '
      'anderen Handy an, dann hast du es auch dort.';
  @override
  String get signOut => 'Abmelden';
  @override
  String get signInKept =>
      'Angemeldet. Dein Profil ist jetzt in deinem Konto gespeichert.';
  @override
  String get signInLoaded =>
      'Angemeldet. Dein gespeichertes Profil ist wieder da.';
  @override
  String get signInFailed => 'Anmelden fehlgeschlagen. Versuch es noch einmal.';
  @override
  String get signedOutDone => 'Abgemeldet. Dein Profil bleibt in deinem Konto.';
  @override
  String get signOutFailed =>
      'Abmelden fehlgeschlagen. Versuch es noch einmal.';
  @override
  String get settingsPrivacy => 'Datenschutz';
  @override
  String get privacyBodyDemo =>
      'Diese Demo behält alles auf diesem Handy, im Arbeitsspeicher. Beim '
      'Schließen der App ist es weg. Nichts wird gesendet.';
  @override
  String get privacyBodyBackend =>
      'Dein Profil wird auf unserem Server in der EU gespeichert, damit es '
      'beim nächsten Öffnen der App noch da ist. Deine Ausflüge bleiben auf '
      'diesem Handy und sind weg, sobald du die App schließt.';
  @override
  String get settingsDelete => 'Meine Daten löschen';
  @override
  String get deleteConfirmTitle => 'Alles löschen?';
  @override
  String get deleteConfirmBody =>
      'Dein Profil und deine Ausflüge sind dann weg. Das lässt sich nicht '
      'rückgängig machen.';
  @override
  String get deleteConfirmBodyAccount =>
      'Dein Profil, deine Ausflüge und dein Konto sind dann weg. Das lässt '
      'sich nicht rückgängig machen.';
  @override
  String get deleteConfirm => 'Löschen';
  @override
  String get deleteDone => 'Alles gelöscht.';
  @override
  String get deleteFailed => 'Löschen fehlgeschlagen. Versuch es noch einmal.';
  @override
  String get settingsCredits => 'Datenquellen';
  @override
  String get creditsBodyDemo =>
      'Demodaten: echte Orte in Köln mit Beispielpreisen, von Hand '
      'eingetragen. Wetterhinweise sind Durchschnittswerte, keine '
      'Vorhersagen.';
  @override
  String get settingsEvents => 'Ereignisprotokoll (Demo)';
  @override
  String get eventsEmpty => 'Noch keine Ereignisse.';
  @override
  String get demoFailNext => 'Demo: nächste Anfrage scheitern lassen';
}
