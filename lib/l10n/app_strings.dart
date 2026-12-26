/// Every text the app shows, as typed getters and methods.
///
/// Each language is a class that implements [AppStrings], so a text that is
/// missing in one language is a compile error, not a silent English
/// fallback. To add a language: copy app_strings_en.dart, translate it and
/// add it to [stringsFor] and [supportedLanguageCodes]. Texts keyed by quiz
/// ids live in maps; test/strings_test.dart checks those in every language.
library;

import '../domain/account.dart';
import '../domain/outing.dart';
import '../domain/services.dart';
import 'app_strings_de.dart';
import 'app_strings_en.dart';

const supportedLanguageCodes = ['en', 'de'];

AppStrings stringsFor(String languageCode) =>
    languageCode == 'de' ? const AppStringsDe() : const AppStringsEn();

abstract class AppStrings {
  const AppStrings();

  String get languageCode;

  // ---- Building blocks ----
  String get appName;

  /// "€20" in English, "20 €" in German.
  String money(int eur);
  String get free;

  /// "a, b, c". Commas only: many items contain an "and" of their own
  /// ("games and tech"), so a closing "and" would read wrong.
  String list(List<String> items) => items.join(', ');

  /// "for you", "for two", "for 4 people".
  String forPeople(int people);

  /// A price range for the whole party: "€72–128", or [free].
  String range(int minEur, int maxEur) {
    if (maxEur == 0) return free;
    if (minEur == maxEur) return money(maxEur);
    final joined = money(maxEur).replaceFirst('$maxEur', '$minEur–$maxEur');
    return joined;
  }

  /// "13:30".
  String clock(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  // ---- Quiz texts, keyed by ids from lib/domain/quiz.dart ----
  /// Question id -> question.
  Map<String, String> get questionTexts;

  /// "question.option" -> label on the answer button.
  Map<String, String> get optionTexts;

  /// "question.option" -> the same answer as it reads inside a sentence.
  Map<String, String> get shortTexts;

  /// "question.option" -> profile sentence, for single-answer questions.
  Map<String, String> get sentenceTexts;

  String question(String id) => questionTexts[id] ?? id;
  String option(String questionId, String optionId) =>
      optionTexts['$questionId.$optionId'] ?? optionId;
  String short(String questionId, String optionId) =>
      shortTexts['$questionId.$optionId'] ?? option(questionId, optionId);

  // ---- Shared ----
  String get demoBanner;
  String get save;
  String get cancel;
  String get retry;
  String get undo;
  String get saveFailed;
  String get loadFailedTitle;
  String get linkFailed;

  // ---- Welcome ----
  String get welcomeTitle;
  String get welcomeBody;
  String get welcomeStepQuiz;
  String get welcomeStepPicks;
  String get welcomeStepWheel;
  String get welcomeStart;

  // ---- Quiz ----
  String quizProgress(int number, int total);
  String get quizSkip;
  String get quizContinue;
  String get quizPickAll;

  // ---- Request ----
  String get requestHeadline;
  String get requestCity;
  String get requestCityHint;
  String get requestCityMissing;
  String get requestCityDemoHint;
  String get requestDay;
  String get dayToday;
  String get dayWeekend;
  String get dayPick;
  String get requestBudget;
  String get requestBudgetOther;
  String get requestBudgetField;
  String get requestBudgetMissing;
  String get requestWho;
  String party(Party party);
  String people(int count);
  String get requestStops;
  String stopsHint(int stops);
  String get requestSubmit;
  String checkinDueTitle(String title);
  String get checkinDueAction;
  String get upcomingTitle;
  String get upcomingAction;
  String get demoSkipDay;
  String get openProfile;
  String get openSettings;

  // ---- Loading ----
  String get loadingTitle;
  String get loadingProfile;
  String get loadingPlaces;
  String get loadingBudget;

  // ---- Picks ----
  String get picksTitle;
  String picksSubtitle(String city, String day, int budgetEur);
  String get badgeSafe;
  String get badgeSurprise;
  String get whyTitle;
  String becauseYouSaid(List<String> answers);
  String get outsideUsual;

  /// Starts the reason of a pick when the profile holds no answers at all.
  String get noAnswersYet;
  String priceForParty(int minEur, int maxEur, int people);
  String get fitsBudget;
  String get overBudget;
  String get estimateNote;
  String setting(Setting setting);
  String stopKind(StopKind kind);
  String get bookAhead;
  String get choose;
  String get notForMe;
  String get spinOffer;
  String get rejectTitle;
  String rejectReason(RejectReason reason);
  String get newPicksLoading;
  String get followUpIntro;
  String emptyTitle(PicksEmptyReason reason, String city);
  String emptyBody(PicksEmptyReason reason);
  String get emptyUseDemoCity;
  String get emptyChangeRequest;
  String get failedTitle;
  String get failedBody;
  String get sourceLabel;
  String get demoCredit;

  // ---- Wheel ----
  String get wheelTitle;
  String get wheelFair;
  String get wheelSpin;
  String wheelResult(String title);
  String get wheelAgain;

  // ---- Plan ----
  String get planTitle;
  String get planBudget;
  String planBudgetLine(int minEur, int maxEur, int capEur);
  String planOpenSite(String place);
  String get planWebsite;
  String get planMaps;
  String get planShare;
  String planText({
    required String day,
    required String title,
    required List<String> stops,
    required int minEur,
    required int maxEur,
    required int people,
  });
  String get planShared;
  String get planByWheel;
  String get planCheckHours;
  String get planAfter;
  String get planDone;
  String weatherTypical(WeatherOutlook outlook);
  String get weatherDressWarm;

  // ---- Check-in ----
  String get checkinTitle;
  String checkinQuestion(String title);
  String get checkinYes;
  String get checkinNo;
  String get checkinRating;
  String stars(int count);
  String get checkinSpent;
  String get checkinNotGone;
  String notGoneReason(NotGoneReason reason);
  String get checkinOneMore;
  String get checkinThanksWent;
  String get checkinMoreLikeThis;
  String get checkinLessLikeThis;
  String get checkinThanksNot;
  String get checkinNext;

  // ---- Profile ----
  String get profileTitle;
  String get profileIntro;
  String get profileEmpty;
  String get profileStartQuiz;
  String profileInterests(List<String> interests);
  String profileDealbreakers(List<String> items);
  String get profilePriceSensitive;
  String get profileNearOnly;
  String profileBeenThere(List<String> places);
  String get profileEdit;
  String get profileRemove;
  String get profileRemoved;
  String get profileEdited;
  String get profileAdd;
  String get profileNoteHint;
  String profileMore(int count);
  String get profileAnswerNow;
  String get profileDemoNote;

  // ---- Settings ----
  String get settingsTitle;
  String get settingsLanguage;
  String get languageSystem;
  String get settingsAccount;
  String get accountGuestBody;
  String continueWith(SignInProvider provider);
  String accountSignedIn(SignInProvider provider, String? email);
  String get accountSignedInBody;
  String get signOut;
  String get signInKept;
  String get signInLoaded;
  String get signInFailed;
  String get signedOutDone;
  String get signOutFailed;
  String get settingsPrivacy;
  String get privacyBodyDemo;
  String get privacyBodyBackend;
  String get settingsDelete;
  String get deleteConfirmTitle;
  String get deleteConfirmBody;
  String get deleteConfirmBodyAccount;
  String get deleteConfirm;
  String get deleteDone;
  String get deleteFailed;
  String get settingsCredits;
  String get creditsBodyDemo;
  String get settingsEvents;
  String get eventsEmpty;
  String get demoFailNext;
}
