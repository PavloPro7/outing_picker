import '../domain/account.dart';
import '../domain/outing.dart';
import '../domain/services.dart';
import 'app_strings.dart';

class AppStringsEn extends AppStrings {
  const AppStringsEn();

  @override
  String get languageCode => 'en';

  @override
  String get appName => 'Outing Picker';

  @override
  String money(int eur) => '€$eur';

  @override
  String get free => 'Free';

  @override
  String forPeople(int people) => switch (people) {
    1 => 'for you',
    2 => 'for two',
    _ => 'for $people people',
  };

  @override
  Map<String, String> get questionTexts => const {
    'interest': 'What pulls you in on a free day?',
    'energy': 'How much energy should a day out take?',
    'novelty': 'New or familiar?',
    'crowds': 'How do you feel about crowds?',
    'company': 'Who do you usually go with?',
    'food': 'What matters about food?',
    'transport': 'How do you get around?',
    'dealbreaker': 'What spoils a day out for you?',
  };

  @override
  Map<String, String> get optionTexts => const {
    'interest.games_tech': 'Games and tech',
    'interest.sport_action': 'Sport and action',
    'interest.food_drinks': 'Food and drinks',
    'interest.nature_quiet': 'Nature and quiet',
    'interest.culture_history': 'Culture and history',
    'interest.music_nightlife': 'Music and nightlife',
    'interest.making_things': 'Making things',
    'interest.markets_shopping': 'Markets and shopping',
    'energy.easy': 'Easy',
    'energy.balanced': 'Balanced',
    'energy.full_power': 'Full power',
    'novelty.surprise_me': 'Surprise me',
    'novelty.mix': 'A mix',
    'novelty.known_safe': 'Known and safe',
    'crowds.love_buzz': 'I love the buzz',
    'crowds.dont_mind': "I don't mind",
    'crowds.avoid': 'I avoid them',
    'company.alone': 'Alone',
    'company.partner': 'With my partner',
    'company.friends': 'With friends',
    'company.family': 'Family with children',
    'food.cheap_good': 'Cheap and good',
    'food.special_places': 'Special places',
    'food.dont_care': "I don't care much",
    'transport.on_foot': 'On foot',
    'transport.public_transport': 'Public transport',
    'transport.car': 'By car',
    'transport.bike_scooter': 'Bike or scooter',
    'dealbreaker.queues': 'Queues',
    'dealbreaker.loud_places': 'Loud places',
    'dealbreaker.long_walks': 'Long walks',
    'dealbreaker.museums': 'Museums',
    'dealbreaker.clubs': 'Clubs',
  };

  @override
  Map<String, String> get shortTexts => const {
    'interest.games_tech': 'games and tech',
    'interest.sport_action': 'sport and action',
    'interest.food_drinks': 'food and drinks',
    'interest.nature_quiet': 'nature and quiet',
    'interest.culture_history': 'culture and history',
    'interest.music_nightlife': 'music and nightlife',
    'interest.making_things': 'making things',
    'interest.markets_shopping': 'markets and shopping',
    'energy.easy': 'easy days',
    'energy.full_power': 'full power',
    'novelty.surprise_me': 'new things',
    'crowds.avoid': 'few crowds',
    'dealbreaker.queues': 'queues',
    'dealbreaker.loud_places': 'loud places',
    'dealbreaker.long_walks': 'long walks',
    'dealbreaker.museums': 'museums',
    'dealbreaker.clubs': 'clubs',
  };

  @override
  Map<String, String> get sentenceTexts => const {
    'energy.easy': 'You like easy days out.',
    'energy.balanced': 'You like a balanced day: some action, some rest.',
    'energy.full_power': 'You want days out at full power.',
    'novelty.surprise_me': 'You want to be surprised with new things.',
    'novelty.mix': 'You like a mix of new and familiar.',
    'novelty.known_safe': 'You prefer places you know are good.',
    'crowds.love_buzz': 'You love places with a buzz.',
    'crowds.dont_mind': "Crowds don't bother you.",
    'crowds.avoid': 'You avoid crowded places.',
    'company.alone': 'You usually go out alone.',
    'company.partner': 'You usually go out with your partner.',
    'company.friends': 'You usually go out with friends.',
    'company.family': 'You usually go out as a family with children.',
    'food.cheap_good': 'Food should be cheap and good.',
    'food.special_places': 'For food you like special places.',
    'food.dont_care': "Food isn't the point of your day out.",
    'transport.on_foot': 'You get around on foot.',
    'transport.public_transport': 'You get around by public transport.',
    'transport.car': 'You get around by car.',
    'transport.bike_scooter': 'You get around by bike or scooter.',
  };

  @override
  String get demoBanner => 'Demo data: real places, example prices.';
  @override
  String get save => 'Save';
  @override
  String get cancel => 'Cancel';
  @override
  String get retry => 'Try again';
  @override
  String get undo => 'Undo';
  @override
  String get saveFailed => "Couldn't save. Try again.";
  @override
  String get loadFailedTitle => "Couldn't load your data";
  @override
  String get linkFailed => "The link couldn't be opened.";

  @override
  String get welcomeTitle => 'Three outings picked for you.';
  @override
  String get welcomeBody =>
      'For your day and your budget. Takes about a minute. No sign-up.';
  @override
  String get welcomeStepQuiz => 'Answer a few quick questions about you.';
  @override
  String get welcomeStepPicks =>
      'Get three plans with real places, a reason and a price range.';
  @override
  String get welcomeStepWheel => "Can't decide? Let the wheel choose.";
  @override
  String get welcomeStart => 'Start';

  @override
  String quizProgress(int number, int total) => 'Question $number of $total';
  @override
  String get quizSkip => 'Skip';
  @override
  String get quizContinue => 'Continue';
  @override
  String get quizPickAll => 'Pick all that fit.';

  @override
  String get requestHeadline => 'What should your day look like?';
  @override
  String get requestCity => 'City';
  @override
  String get requestCityHint => 'Type a city';
  @override
  String get requestCityMissing => 'Type a city first.';
  @override
  String get requestCityDemoHint => 'The demo only knows Köln.';
  @override
  String get requestDay => 'Day';
  @override
  String get dayToday => 'Today';
  @override
  String get dayWeekend => 'This weekend';
  @override
  String get dayPick => 'Pick a date';
  @override
  String get requestBudget => 'Budget for everyone';
  @override
  String get requestBudgetOther => 'Other';
  @override
  String get requestBudgetField => 'Budget in euros';
  @override
  String get requestBudgetMissing => 'Type a budget first.';
  @override
  String get requestWho => "Who's going?";
  @override
  String party(Party party) => switch (party) {
    Party.alone => 'Just me',
    Party.partner => 'Two of us',
    Party.friends => 'Friends',
    Party.family => 'Family',
  };
  @override
  String people(int count) => count == 1 ? '1 person' : '$count people';
  @override
  String get requestStops => 'Stops';
  @override
  String stopsHint(int stops) => switch (stops) {
    1 => 'Just the main thing',
    2 => 'The main thing and food',
    _ => 'The main thing, food and something in between',
  };
  @override
  String get requestSubmit => 'Show my three picks';
  @override
  String checkinDueTitle(String title) => 'How was “$title”?';
  @override
  String get checkinDueAction => 'Tell me in 10 seconds';
  @override
  String get upcomingTitle => 'Your plan';
  @override
  String get upcomingAction => 'Open plan';
  @override
  String get demoSkipDay => 'Demo: jump to the day after';
  @override
  String get openProfile => 'Your profile';
  @override
  String get openSettings => 'Settings';

  @override
  String get loadingTitle => 'Picking for you…';
  @override
  String get loadingProfile => 'Reading your profile';
  @override
  String get loadingPlaces => 'Finding places';
  @override
  String get loadingBudget => 'Checking the budget';

  @override
  String get picksTitle => 'Your three picks';
  @override
  String picksSubtitle(String city, String day, int budgetEur) =>
      '$city · $day · up to ${money(budgetEur)}';
  @override
  String get badgeSafe => 'Safe bet';
  @override
  String get badgeSurprise => 'Surprise pick';
  @override
  String get whyTitle => 'Why this is for you';
  @override
  String becauseYouSaid(List<String> answers) =>
      'Because you said: ${list(answers)}.';
  @override
  String get outsideUsual => 'Outside your usual:';
  @override
  String get noAnswersYet =>
      'No answers from you yet, so this is a general pick.';
  @override
  String priceForParty(int minEur, int maxEur, int people) => maxEur == 0
      ? free
      : 'About ${range(minEur, maxEur)} ${forPeople(people)}';
  @override
  String get fitsBudget => 'Estimated to fit your budget';
  @override
  String get overBudget => 'Could go over your budget';
  @override
  String get estimateNote => 'Prices are estimates.';
  @override
  String setting(Setting setting) => switch (setting) {
    Setting.indoor => 'Indoors',
    Setting.outdoor => 'Outdoors',
    Setting.mixed => 'Indoors and outdoors',
  };
  @override
  String stopKind(StopKind kind) => switch (kind) {
    StopKind.activity => 'Main stop',
    StopKind.food => 'Food',
    StopKind.between => 'In between',
  };
  @override
  String get bookAhead => 'Book ahead';
  @override
  String get choose => 'Choose';
  @override
  String get notForMe => 'Not for me';
  @override
  String get spinOffer => "Can't decide? Spin the wheel";
  @override
  String get rejectTitle => "What's wrong with it?";
  @override
  String rejectReason(RejectReason reason) => switch (reason) {
    RejectReason.tooExpensive => 'Too expensive',
    RejectReason.notMyThing => 'Not my thing',
    RejectReason.beenThere => 'Been there',
    RejectReason.tooFar => 'Too far',
  };
  @override
  String get newPicksLoading => 'Finding three new picks…';
  @override
  String get followUpIntro =>
      'One question first, so the next picks fit better.';
  @override
  String emptyTitle(PicksEmptyReason reason, String city) => switch (reason) {
    PicksEmptyReason.unknownCity => "The demo doesn't know $city yet",
    PicksEmptyReason.budgetTooLow => 'Nothing fits this budget',
    PicksEmptyReason.tooLate => 'Too late for that day',
    PicksEmptyReason.nothingLeft => "You've seen everything I have",
  };
  @override
  String emptyBody(PicksEmptyReason reason) => switch (reason) {
    PicksEmptyReason.unknownCity =>
      'The demo data only covers Köln. Try Köln to see how picks look.',
    PicksEmptyReason.budgetTooLow => 'Try a higher budget or fewer stops.',
    PicksEmptyReason.tooLate =>
      'Every plan I have for that day would already have started. '
          'Pick a later day.',
    PicksEmptyReason.nothingLeft =>
      'Change the day, the budget or the stops to get new picks.',
  };
  @override
  String get emptyUseDemoCity => 'Use Köln';
  @override
  String get emptyChangeRequest => 'Change the request';
  @override
  String get failedTitle => "That didn't work";
  @override
  String get failedBody =>
      "The picks couldn't be loaded. Your request is still here.";
  @override
  String get sourceLabel => 'Source';
  @override
  String get demoCredit => 'Demo data: real places, example prices';

  @override
  String get wheelTitle => 'Let the wheel decide';
  @override
  String get wheelFair => 'Every pick has the same chance.';
  @override
  String get wheelSpin => 'Spin';
  @override
  String wheelResult(String title) => 'The wheel says: $title';
  @override
  String get wheelAgain => 'Spin again';

  @override
  String get planTitle => 'Your plan';
  @override
  String get planBudget => 'Budget';
  @override
  String planBudgetLine(int minEur, int maxEur, int capEur) =>
      '${range(minEur, maxEur)} of your ${money(capEur)}';
  @override
  String planOpenSite(String place) => 'Open the $place website';
  @override
  String get planWebsite => 'Website';
  @override
  String get planMaps => 'Open in Maps';
  @override
  String get planShare => 'Copy the plan';
  @override
  String get planShared => 'Plan copied.';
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
      '${priceForParty(minEur, maxEur, people)} (estimate)';
  @override
  String get planByWheel => 'Chosen by the wheel';
  @override
  String get planCheckHours =>
      "Times are suggestions. Check opening hours and prices on the venue's "
      'website.';
  @override
  String get planAfter => "The day after, I'll ask how it went.";
  @override
  String get planDone => 'Done';
  @override
  String weatherTypical(WeatherOutlook outlook) =>
      'Typical for this time of year: ${outlook.lowC} to ${outlook.highC} °C. '
      'Not a forecast.';
  @override
  String get weatherDressWarm => 'Part of this plan is outdoors: dress warm.';

  @override
  String get checkinTitle => 'How was it?';
  @override
  String checkinQuestion(String title) => 'Did you do “$title”?';
  @override
  String get checkinYes => 'Yes';
  @override
  String get checkinNo => 'No, not this time';
  @override
  String get checkinRating => 'How good was it?';
  @override
  String stars(int count) => '$count of 5';
  @override
  String get checkinSpent => 'What did it cost in total? (optional)';
  @override
  String get checkinNotGone => 'What got in the way?';
  @override
  String notGoneReason(NotGoneReason reason) => switch (reason) {
    NotGoneReason.noTime => 'No time',
    NotGoneReason.weather => 'Weather',
    NotGoneReason.companyCancelled => 'The others cancelled',
    NotGoneReason.bookingFailed => "Booking didn't work",
    NotGoneReason.changedMind => 'Changed my mind',
  };
  @override
  String get checkinOneMore => 'One more question, if you like';
  @override
  String get checkinThanksWent => 'Thanks. Your profile is updated.';
  @override
  String get checkinMoreLikeThis => 'Noted: more like this.';
  @override
  String get checkinLessLikeThis => 'Noted: less like this.';
  @override
  String get checkinThanksNot => 'No problem. Next time.';
  @override
  String get checkinNext => 'Next three picks';

  @override
  String get profileTitle => 'Your profile';
  @override
  String get profileIntro =>
      "This is what I believe about you. Change anything that's wrong.";
  @override
  String get profileEmpty => "I don't know anything about you yet.";
  @override
  String get profileStartQuiz => 'Answer a few questions';
  @override
  String profileInterests(List<String> interests) =>
      'On a free day, this pulls you in: ${list(interests)}.';
  @override
  String profileDealbreakers(List<String> items) =>
      'These spoil a day out for you: ${list(items)}.';
  @override
  String get profilePriceSensitive =>
      'Some picks were too expensive, so I aim below your budget.';
  @override
  String get profileNearOnly => "You don't want to travel far inside the city.";
  @override
  String profileBeenThere(List<String> places) =>
      "You've already been to: ${list(places)}.";
  @override
  String get profileEdit => 'Edit';
  @override
  String get profileRemove => 'Remove';
  @override
  String get profileRemoved => 'Removed.';
  @override
  String get profileEdited => 'Edited by you';
  @override
  String get profileAdd => 'Add something about me';
  @override
  String get profileNoteHint => 'For example: I love anything with a view.';
  @override
  String profileMore(int count) => count == 1
      ? '1 more question makes the picks better'
      : '$count more questions make the picks better';
  @override
  String get profileAnswerNow => 'Answer now';
  @override
  String get profileDemoNote =>
      'Demo: the picks use your quiz answers only. Sentences you write '
      "yourself are shown here but don't change the picks yet.";

  @override
  String get settingsTitle => 'Settings';
  @override
  String get settingsLanguage => 'Language';
  @override
  String get languageSystem => 'Same as the device';
  @override
  String get settingsAccount => 'Account';
  @override
  String get accountGuestBody =>
      'Sign in to keep your profile when you change or reset your phone. '
      'The app works without it.';
  @override
  String continueWith(SignInProvider provider) => switch (provider) {
    SignInProvider.google => 'Continue with Google',
    SignInProvider.apple => 'Continue with Apple',
  };
  @override
  String accountSignedIn(SignInProvider provider, String? email) {
    final name = switch (provider) {
      SignInProvider.google => 'Google',
      SignInProvider.apple => 'Apple',
    };
    return email == null
        ? 'Signed in with $name.'
        : 'Signed in with $name as $email.';
  }

  @override
  String get accountSignedInBody =>
      'Your profile is saved in your account. Sign in on another phone to '
      'get it back there.';
  @override
  String get signOut => 'Sign out';
  @override
  String get signInKept =>
      'Signed in. Your profile is now saved in your account.';
  @override
  String get signInLoaded => 'Signed in. Your saved profile is back.';
  @override
  String get signInFailed => "Couldn't sign in. Try again.";
  @override
  String get signedOutDone => 'Signed out. Your profile stays in your account.';
  @override
  String get signOutFailed => "Couldn't sign out. Try again.";
  @override
  String get settingsPrivacy => 'Privacy';
  @override
  String get privacyBodyDemo =>
      'This demo keeps everything on this phone, in memory. Closing the app '
      'erases it. Nothing is sent anywhere.';
  @override
  String get privacyBodyBackend =>
      'Your profile is saved on our server in the EU, so it is still there '
      'when you open the app again. Your outings stay on this phone and '
      'are erased when you close the app.';
  @override
  String get settingsDelete => 'Delete my data';
  @override
  String get deleteConfirmTitle => 'Delete everything?';
  @override
  String get deleteConfirmBody =>
      "Your profile and your outings will be gone. This can't be undone.";
  @override
  String get deleteConfirmBodyAccount =>
      'Your profile, your outings and your account will be gone. This '
      "can't be undone.";
  @override
  String get deleteConfirm => 'Delete';
  @override
  String get deleteDone => 'Everything is deleted.';
  @override
  String get deleteFailed => "Couldn't delete. Try again.";
  @override
  String get settingsCredits => 'Data sources';
  @override
  String get creditsBodyDemo =>
      'Demo data: real places in Köln with example prices, typed in by '
      'hand. Weather notes are seasonal averages, not forecasts.';
  @override
  String get settingsEvents => 'Event log (demo)';
  @override
  String get eventsEmpty => 'No events yet.';
  @override
  String get demoFailNext => 'Demo: make the next request fail';
}
