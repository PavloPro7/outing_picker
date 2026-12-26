# Outing Picker (working name)

Three personal picks for a day out, inside your budget: a short quiz, three
plans with real places, a reason and a price range, a wheel for when you
can't decide, and a question the day after.

This is **Stage 1**, the whole flow in English and German on **demo data**,
plus the start of Stage 2: with a backend configured, the profile is saved in
Supabase and people can sign in with Google or Apple. There is no AI model
and no live place data yet.

![All screens](docs/overview-en.png)

German: `docs/overview-de.png`. Dark theme: `docs/overview-dark.png`.

## Run it

Copy `.env.example` to `.env` once, then:

```
flutter pub get
flutter run
```

Made with Flutter 3.47.2 (Dart 3.13). With the empty `.env` from the example
the app needs no keys and no accounts and keeps everything in memory. See
"Backend and sign-in" below for the real values.

```
flutter analyze
flutter test
flutter test tool/screenshots.dart   # redraws the pictures in docs/
```

### Release build for Google Play

Release builds are signed with an upload key that is not in git. Put a file
`android/key.properties` next to `android/build.gradle.kts`:

```
storePassword=<password of the keystore>
keyPassword=<password of the key>
keyAlias=upload
storeFile=C:/path/to/upload-keystore.jks
```

Then run `flutter build appbundle`. The bundle is written to
`build/app/outputs/bundle/release/app-release.aab`. Without that file the
release build is signed with the debug key, which Google Play rejects.

## What works

- **Welcome and quiz.** Eight questions, each can be skipped. Deal-breakers
  are question two. Leaving half way keeps the answers given so far.
- **Request.** City, day, total budget, who is going, one to three stops.
  Filled in at the start: Köln, this weekend, two stops.
- **Three picks.** Each with its stops, a reason built only from answers
  that match, a price range for the whole party, a budget check and the
  source of the data.
- **Not for me.** One tap for the reason. The profile learns from it. When
  all three are turned down, new ones load once; after that one profile
  question comes first.
- **Wheel.** Offered while at least two picks are left. Every pick has the
  same chance.
- **Plan.** Stops in order of time, the budget bar, a seasonal weather note,
  a button that opens the venue's website, Maps links, "Copy the plan".
- **Check-in.** Due the day after the outing and shown first on the home
  screen. Asks whether you went, how good it was and what it cost, or what
  got in the way.
- **Profile.** What the app believes, in plain sentences. Each one can be
  reworded or removed, and you can add your own.
- **Settings.** Language, what is stored, delete my data, data sources.

Every state has a screen: loading, empty (unknown city, budget too low, too
late for that day, nothing left), error with retry.

## What is demo, said plainly

- **Places.** 20 real places in Köln and 12 plans built from them, typed in
  by hand in `lib/data/demo/demo_catalog.dart`. Names, addresses and opening
  hours were looked up once in December 2026 and can be out of date.
- **Prices.** Rough per-person estimates by category, not the venues' price
  lists. The app calls them estimates everywhere and never promises a total.
- **The engine.** Rules, not AI (`demo_pick_service.dart`). The rules are
  real: the budget cap on the upper estimate, the season, opening hours,
  the time of day, deal-breakers and the ranking by the quiz answers. Other
  cities get an honest "the demo doesn't know this city".
- **Storage.** Without a backend in `.env`: in memory, so closing the app
  erases the profile and the plans. With a backend: the profile is saved in
  Supabase; the plans are still in memory.
- **Weather.** Typical values for the month, typed in by hand. Not a
  forecast, and the app says so.
- **Events.** Counted on the phone only. Settings shows the log.
- **Learning.** A first, simple version: "too expensive" lowers the cap by
  a fifth, "too far" keeps to the centre, "been there" and a finished outing
  remove the place, ratings move the weight of an interest. Sentences you
  write yourself are shown but do not change the picks yet.

Demo-only controls: "jump to the day after" (on the plan and the home
screen) and "make the next request fail" (Settings).

This demo can show whether people understand the flow, where they stall and
which card they tap. It cannot show that picks are good, that prices hold,
or that anyone goes out, comes back or pays.

## How it is built

```
lib/
  domain/     models and rules: no Flutter, no storage, no vendor types
    services.dart   the seams: PickService, ProfileRepository,
                    OutingRepository, PlaceSource, WeatherSource,
                    Analytics, LinkOpener, Clock
  data/
    demo/     the demo engine, catalog, cities, seasonal weather
    memory/   in-memory storage and event log
    platform/ the only file that imports url_launcher
  app/        AppState (one ChangeNotifier), AppScope, theme, AppServices
  features/   one folder per screen
  l10n/       every text, as one class per language
  main.dart   the composition root
test/         fakes (test-only) and about 140 tests
tool/         screenshots.dart
```

- **Swapping demo for real** is one line per service in `lib/main.dart`.
  The interfaces speak only in domain models, so nothing else changes.
- **No state or DI package.** `AppState` is handed down by an
  `InheritedNotifier`; services enter through constructors.
- **Texts.** `AppStrings` is an abstract class and each language implements
  it, so a missing translation is a compile error. To add a language, copy
  `app_strings_en.dart`, translate it and add it to `stringsFor`.
- **Tests.** The rules (engine, learning, budget, wheel, dates), the picks
  controller, every screen, the whole loop from Welcome to the check-in and
  back, and a walk through all screens on a 320 by 640 phone with 30% larger
  text in both languages. Layout overflows fail that test.

### Backend and sign-in

The backend is a Supabase project. `.env` (not in Git, see `.env.example`)
holds its URL and publishable key and the two public Google client IDs. They
ship inside the app, so no secret belongs there.

- **Guests first.** The first save starts a nameless guest account, so the
  profile is stored without any sign-up. "Continue with Google" (Android and
  iPhone) or "Continue with Apple" (iPhone) in Settings attaches that sign-in
  to the same account. If the sign-in already has an account, the app
  switches to it and shows the profile stored there.
- **Database.** `supabase/migrations` creates four private tables and three
  functions: `load_profile`, `save_profile`, `delete_my_data`. The tables are
  closed to the Data API; the functions work only on the caller's own rows.
- **Deleting.** "Delete my data" removes the profile and then the account,
  through the `delete-account` function in `supabase/functions`.
- **Code.** `lib/domain/account.dart` is the seam. The rules live in
  `lib/data/account`, free of any backend package; `lib/data/supabase` holds
  the thin wrappers around Supabase, Google and Apple.

The Supabase project is linked to this repository (Supabase dashboard,
Project Settings, Integrations, with "Deploy to production" on). A push to
`main` applies every new file in `supabase/migrations` to the live database
and deploys the functions named in `supabase/config.toml`. So the database is
changed by adding a migration file here and pushing it, not by hand in the
dashboard.

Set once in the Supabase dashboard (Authentication, Sign In / Providers):
anonymous sign-ins and manual linking on, Google with the Web and iOS client
IDs, Apple with the bundle ID `app.outingpicker`.

For an iOS build, copy `ios/Flutter/Auth.xcconfig.example` to
`Auth.xcconfig` and put the turned-around Google iOS client ID in it.

This repository is public: no password, key or token belongs in `supabase/`.

### Events

`quiz_started`, `quiz_skipped` (with the question number), `quiz_completed`,
`picks_requested`, `picks_shown`, `picks_empty`, `picks_failed`,
`pick_rejected` (with the reason), `pick_chosen` (tap or wheel, badge, card
position), `wheel_spun`, `link_opened`, `checkin_answered` (with the reason
when the outing did not happen), `outing_went`, `data_deleted`.

## Before the next stage

- **Stage 0 is still open:** check the place-data route (Gemini "Grounding
  with Google Maps": terms for a German billing address, 18+, English-only
  answers, sources under each pick, no caching, no click tracking on source
  links). The code is prepared for it: `PickStop.placeId`,
  `PickSet.languageCode`, `SourceCredit`, and the note at
  `OutingRepository` on what may be stored. Venue links are logged with
  `link_opened` today because they are typed in by hand; provider source
  links must not be.
- **Open after adding sign-in:**
  - The privacy policy, Google Play's Data safety form and Apple's App
    Privacy answers must say that the profile is stored on a server, before
    a version with a backend ships.
  - The Google button shows a plain icon. Google's rules for this button ask
    for its own mark.
  - Apple asks apps to revoke Sign in with Apple tokens when an account is
    deleted. `delete-account` does not do that yet.
  - Guest accounts are never cleaned up. Old ones should be deleted on a
    schedule.
  - Outings are not stored on the server yet.
  - With a backend and no network, the app stops at "couldn't load" with a
    retry button.
- **Name and ids are placeholders.** The name is in `AndroidManifest.xml`
  (`android:label`), `Info.plist` (`CFBundleDisplayName`) and `appName` in
  both string classes. The id `app.outingpicker` is in
  `android/app/build.gradle.kts` (namespace, applicationId), the package of
  `MainActivity.kt` and the iOS bundle identifier.

Left for later on purpose (from the review before the build):

| Later | Stage |
| --- | --- |
| Age check and privacy note, outings on the server | 2 |
| Real pick engine and place data | 3 and 4 |
| Local reminder for the check-in, a reply after "Not for me", learning that ages | 5 |
| Invitation-style share text, a sample card on Welcome, a quiz shortcut, which card leads, a per-person budget line, the wording of "Choose" | 6, decided by the event log |

## The first thing to check

On a phone set to German with a large font: go through the whole loop once,
from Welcome to the check-in (use "jump to the day after") and back to new
picks. Wherever you get stuck is the first fix.
