# Outing Picker (working name)

Three personal picks for a day out, inside your budget: a short quiz, three
plans with real places, a reason and a price range, a wheel for when you
can't decide, and a question the day after.

This is **Stage 1**: the whole flow, in English and German, running on
**demo data**. There is no AI model, no backend and no live place data yet.

![All screens](docs/overview-en.png)

German: `docs/overview-de.png`. Dark theme: `docs/overview-dark.png`.

## Run it

```
flutter pub get
flutter run
```

Made with Flutter 3.47.2 (Dart 3.13). It needs no keys and no accounts.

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
- **Storage.** In memory. Closing the app erases the profile and the plans.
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

### Backend (prepared, not used yet)

The backend will be a Supabase project. Its files live in `supabase/`:
`config.toml` now, and from Stage 2 on `migrations/` (database changes) and
`functions/` (server functions).

Once the Supabase project is linked to this repository (Supabase dashboard,
Project Settings, Integrations, with "Deploy to production" on), a push to
`main` applies every new file in `supabase/migrations` to the live database
and deploys the functions named in `config.toml`. So the database is changed
by adding a migration file here and pushing it, not by hand in the dashboard.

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
- **Name and ids are placeholders.** The name is in `AndroidManifest.xml`
  (`android:label`), `Info.plist` (`CFBundleDisplayName`) and `appName` in
  both string classes. The id `app.outingpicker` is in
  `android/app/build.gradle.kts` (namespace, applicationId), the package of
  `MainActivity.kt` and the iOS bundle identifier.

Left for later on purpose (from the review before the build):

| Later | Stage |
| --- | --- |
| Age check and privacy note, backend storage | 2 |
| Real pick engine and place data | 3 and 4 |
| Local reminder for the check-in, a reply after "Not for me", learning that ages | 5 |
| Invitation-style share text, a sample card on Welcome, a quiz shortcut, which card leads, a per-person budget line, the wording of "Choose" | 6, decided by the event log |

## The first thing to check

On a phone set to German with a large font: go through the whole loop once,
from Welcome to the check-in (use "jump to the day after") and back to new
picks. Wherever you get stuck is the first fix.
