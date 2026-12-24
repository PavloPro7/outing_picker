/// Demo data for Köln: real places, example prices.
///
/// Names, addresses and opening hours were looked up once in December 2026
/// and can be out of date; the app tells the user to check the venue's
/// site. Prices are rough per-person estimates by category, not the
/// venues' price lists, and the app says so on screen. The two Christmas
/// markets carry their 2026 dates. Places without hours here have none on
/// record.
/// Nothing here comes from a live source: the real pick engine replaces
/// this file in Stage 3.
library;

import '../../domain/outing.dart';
import '../../domain/quiz.dart';

class Bilingual {
  const Bilingual(this.en, this.de);

  final String en;
  final String de;

  String of(String languageCode) => languageCode == 'de' ? de : en;
}

class DemoPlace {
  const DemoPlace({
    required this.name,
    required this.what,
    required this.area,
    this.central = true,
    this.address,
    this.minPp = 0,
    this.maxPp = 0,
    this.setting = Setting.indoor,
    this.website,
    this.bookAhead = false,
    this.busy = false,
    this.openFrom,
    this.openUntil,
    this.hours,
  });

  final String name;
  final Bilingual what;

  /// The part of town.
  final String area;

  /// False when the place is a tram or car ride from the centre.
  final bool central;
  final String? address;

  /// Estimated price per person in euros.
  final int minPp;
  final int maxPp;
  final Setting setting;
  final String? website;
  final bool bookAhead;

  /// Crowded as a rule, with queues. Left out for people who avoid that.
  final bool busy;

  /// Set for seasonal places: first and last day they are open.
  final DateTime? openFrom;
  final DateTime? openUntil;

  /// Opening hours by weekday (Monday is 1), in minutes after midnight.
  /// A weekday that is missing is closed. Null means the hours are not
  /// known here and the app only says "check the opening hours".
  final Map<int, (int, int)>? hours;

  String get id => name.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-');

  bool inSeason(DateTime day) {
    final from = openFrom;
    final until = openUntil;
    if (from == null || until == null) return true;
    return !day.isBefore(from) && !day.isAfter(until);
  }

  /// True when a visit of [minutes] starting at [startMinutes] fits the
  /// opening hours of [day], or when the hours are not known.
  bool openAt(DateTime day, int startMinutes, {int minutes = 60}) {
    if (!inSeason(day)) return false;
    final known = hours;
    if (known == null) return true;
    final window = known[day.weekday];
    if (window == null) return false;
    return startMinutes >= window.$1 && startMinutes + minutes <= window.$2;
  }
}

class DemoPlan {
  const DemoPlan({
    required this.id,
    required this.title,
    required this.why,
    required this.main,
    required this.food,
    required this.between,
    required this.interests,
    this.mainKind = StopKind.activity,
    this.seasonalBetween,
    this.seasonalTitle,
    this.energy = const {'balanced'},
    this.caution,
    this.unusual = false,
    this.loud = false,
    this.crowded = false,
    this.museum = false,
    this.nightlife = false,
    this.longWalk = false,
    this.shopping = false,
    this.startMain = 13 * 60 + 30,
    this.startFood = 11 * 60,
    this.startBetween = 16 * 60 + 30,
  });

  final String id;
  final Bilingual title;

  /// One line about the plan itself. The engine adds the user's answers.
  final Bilingual why;
  final DemoPlace main;
  final DemoPlace food;
  final DemoPlace between;
  final List<String> interests;
  final StopKind mainKind;

  /// Used instead of [between] while it is open.
  final DemoPlace? seasonalBetween;

  /// Used instead of [title] when [seasonalBetween] is part of the plan.
  final Bilingual? seasonalTitle;
  final Set<String> energy;
  final Bilingual? caution;

  /// Something most people have not heard of: a surprise candidate.
  final bool unusual;
  final bool loud;
  final bool crowded;
  final bool museum;
  final bool nightlife;
  final bool longWalk;

  /// The point of the plan is shops, which are closed on Sundays in Germany.
  final bool shopping;

  /// Suggested start times, in minutes after midnight.
  final int startMain;
  final int startFood;
  final int startBetween;
}

// ---- Opening hours, looked up once in December 2026 ---------------------------

const _everyDay9to18 = {
  1: (9 * 60, 18 * 60),
  2: (9 * 60, 18 * 60),
  3: (9 * 60, 18 * 60),
  4: (9 * 60, 18 * 60),
  5: (9 * 60, 18 * 60),
  6: (9 * 60, 18 * 60),
  7: (9 * 60, 18 * 60),
};

const _hSeventhSpace = {
  2: (15 * 60, 22 * 60),
  3: (15 * 60, 22 * 60),
  4: (15 * 60, 22 * 60),
  5: (15 * 60, 24 * 60),
  6: (11 * 60, 24 * 60),
  7: (11 * 60, 20 * 60),
};

const _hElement = {
  1: (9 * 60, 23 * 60),
  2: (9 * 60, 23 * 60),
  3: (9 * 60, 23 * 60),
  4: (9 * 60, 23 * 60),
  5: (9 * 60, 23 * 60),
  6: (9 * 60, 23 * 60),
  7: (9 * 60, 23 * 60),
};

const _hChamber = {
  5: (14 * 60 + 30, 22 * 60),
  6: (11 * 60, 22 * 60),
  7: (11 * 60, 21 * 60),
};

const _hKartcenter = {
  1: (14 * 60, 22 * 60),
  3: (14 * 60, 22 * 60),
  4: (14 * 60, 22 * 60),
  5: (13 * 60, 23 * 60),
  6: (11 * 60, 21 * 60),
  7: (10 * 60, 21 * 60),
};

const _hHolocafe = {
  3: (15 * 60 + 30, 21 * 60),
  4: (15 * 60 + 30, 21 * 60),
  5: (15 * 60 + 30, 21 * 60),
  6: (12 * 60, 22 * 60),
  7: (12 * 60, 18 * 60),
};

const _hKaffeesaurus = {
  1: (8 * 60, 19 * 60),
  2: (8 * 60, 19 * 60),
  3: (8 * 60, 19 * 60),
  4: (8 * 60, 19 * 60),
  5: (8 * 60, 21 * 60),
  6: (9 * 60, 21 * 60),
  7: (9 * 60, 18 * 60),
};

const _hBuur = {
  1: (9 * 60, 16 * 60),
  2: (9 * 60, 16 * 60),
  3: (9 * 60, 16 * 60),
  4: (9 * 60, 16 * 60),
  5: (9 * 60, 18 * 60),
  6: (9 * 60, 18 * 60),
  7: (9 * 60, 18 * 60),
};

const _hLuz = {
  2: (10 * 60, 22 * 60),
  3: (10 * 60, 22 * 60),
  4: (10 * 60, 23 * 60 + 30),
  5: (10 * 60, 25 * 60),
  6: (10 * 60, 25 * 60),
  7: (10 * 60, 20 * 60),
};

const _hAdeli = {
  1: (9 * 60, 18 * 60),
  2: (9 * 60, 18 * 60),
  3: (9 * 60, 18 * 60),
  4: (9 * 60, 18 * 60),
  5: (9 * 60, 18 * 60),
  6: (10 * 60, 18 * 60),
  7: (10 * 60, 18 * 60),
};

const _hMarketCathedral = {
  1: (11 * 60, 21 * 60),
  2: (11 * 60, 21 * 60),
  3: (11 * 60, 21 * 60),
  4: (11 * 60, 22 * 60),
  5: (11 * 60, 22 * 60),
  6: (10 * 60, 22 * 60),
  7: (11 * 60, 21 * 60),
};

const _hMarketNeumarkt = {
  2: (11 * 60, 21 * 60),
  3: (11 * 60, 21 * 60),
  4: (11 * 60, 21 * 60),
  5: (11 * 60, 22 * 60),
  6: (11 * 60, 22 * 60),
  7: (11 * 60, 21 * 60),
};

// ---- Places ---------------------------------------------------------------

const _seventhSpace = DemoPlace(
  name: '7th Space Köln',
  what: Bilingual(
    'Free-roam VR games, mini golf and racing simulators under one roof.',
    'Free-Roam-VR, Minigolf und Rennsimulatoren unter einem Dach.',
  ),
  area: 'Innenstadt',
  address: 'Mittelstraße 20-24, 50672 Köln',
  minPp: 20,
  maxPp: 35,
  website: 'https://www.7th-space.com/',
  bookAhead: true,
  hours: _hSeventhSpace,
);

const _battleKart = DemoPlace(
  name: 'BattleKart Köln',
  what: Bilingual(
    'Electric karts on a track that turns into a video game, with modes '
        'like a kart battle or snake.',
    'Elektro-Karts auf einer Bahn, die zum Videospiel wird – mit Modi wie '
        'Kart-Battle oder Snake.',
  ),
  area: 'Ossendorf',
  central: false,
  address: 'Butzweilerstraße 35-39, 50829 Köln',
  minPp: 20,
  maxPp: 40,
  website: 'https://www.battlekart.com/de/koeln/',
  bookAhead: true,
);

const _elementBoulders = DemoPlace(
  name: 'ELEMENT Boulders Köln City',
  what: Bilingual(
    'Bouldering in the city centre, with routes from beginner level up.',
    'Bouldern mitten in der Innenstadt, mit Routen ab Einsteiger-Niveau.',
  ),
  area: 'Innenstadt',
  address: 'Schildergasse 70, 50667 Köln',
  minPp: 12,
  maxPp: 20,
  website: 'https://koeln.element-boulders.de/start.html',
  hours: _hElement,
);

const _theChamber = DemoPlace(
  name: 'THE CHAMBER',
  what: Bilingual(
    'Escape games in VR and in real rooms, played as a team.',
    'Escape Games in VR und in echten Räumen – als Team.',
  ),
  area: 'Innenstadt',
  address: 'Am Rinkenpfuhl 20/26, 50676 Köln',
  minPp: 25,
  maxPp: 35,
  bookAhead: true,
  hours: _hChamber,
);

const _kartcenter = DemoPlace(
  name: 'Kartcenter Cologne',
  what: Bilingual(
    'Classic indoor go-karting with timed laps.',
    'Klassisches Indoor-Kart mit Rundenzeiten.',
  ),
  area: 'Rodenkirchen',
  central: false,
  address: 'Kelvinstraße 5-7, 50996 Köln',
  minPp: 20,
  maxPp: 40,
  hours: _hKartcenter,
);

const _holocafe = DemoPlace(
  name: 'Holocafé Köln',
  what: Bilingual(
    'VR arena for small teams: escape adventures and arcade games.',
    'VR-Arena für kleine Teams: Escape-Abenteuer und Arcade-Spiele.',
  ),
  area: 'Mülheim',
  central: false,
  address: 'Schanzenstraße 6, 51063 Köln',
  minPp: 15,
  maxPp: 30,
  bookAhead: true,
  hours: _hHolocafe,
);

const _museumLudwig = DemoPlace(
  name: 'Museum Ludwig',
  what: Bilingual(
    'Modern and contemporary art right next to the cathedral.',
    'Moderne und zeitgenössische Kunst direkt neben dem Dom.',
  ),
  area: 'Innenstadt',
  minPp: 10,
  maxPp: 15,
);

const _chocolateMuseum = DemoPlace(
  name: 'Schokoladenmuseum Köln',
  what: Bilingual(
    'The chocolate museum on the Rhine, with a look at how chocolate is made.',
    'Das Schokoladenmuseum am Rhein – mit Blick in die Herstellung.',
  ),
  area: 'Rheinauhafen',
  minPp: 14,
  maxPp: 18,
);

const _flora = DemoPlace(
  name: 'Flora & Botanischer Garten',
  what: Bilingual(
    'Historic park and botanical garden. Free to enter.',
    'Historischer Park und botanischer Garten. Eintritt frei.',
  ),
  area: 'Riehl',
  central: false,
  setting: Setting.outdoor,
);

const _kaffeesaurus = DemoPlace(
  name: 'Kaffeesaurus',
  what: Bilingual(
    'Brunch café and coffee roastery at Friesenplatz.',
    'Brunch-Café und Kaffeerösterei am Friesenplatz.',
  ),
  area: 'Innenstadt',
  address: 'Friesenplatz 15, 50672 Köln',
  minPp: 15,
  maxPp: 22,
  website: 'https://www.kaffeesaurus.com/',
  hours: _hKaffeesaurus,
);

const _cafeBuur = DemoPlace(
  name: 'Café Buur',
  what: Bilingual(
    'Brunch café known for very large plates.',
    'Brunch-Café, bekannt für sehr große Portionen.',
  ),
  area: 'Belgisches Viertel',
  address: 'Richard-Wagner-Str. 28, 50674 Köln',
  minPp: 16,
  maxPp: 24,
  website: 'https://www.cafebuur.de/',
  hours: _hBuur,
);

const _caprista = DemoPlace(
  name: 'Café Caprista',
  what: Bilingual(
    'Breakfast and brunch in the Belgian Quarter.',
    'Frühstück und Brunch im Belgischen Viertel.',
  ),
  area: 'Belgisches Viertel',
  address: 'Flandrische Str. 15, 50674 Köln',
  minPp: 14,
  maxPp: 20,
  hours: _everyDay9to18,
);

const _cafeLuz = DemoPlace(
  name: 'CAFE LUZ',
  what: Bilingual(
    'Café by day and bar at night, in the Belgian Quarter.',
    'Tagsüber Café, abends Bar – im Belgischen Viertel.',
  ),
  area: 'Belgisches Viertel',
  address: 'Brüsseler Str. 66, 50674 Köln',
  minPp: 10,
  maxPp: 18,
  hours: _hLuz,
);

const _adeli = DemoPlace(
  name: 'Adeli',
  what: Bilingual(
    'Bagels, cake and coffee near Friesenplatz.',
    'Bagels, Kuchen und Kaffee nahe Friesenplatz.',
  ),
  area: 'Innenstadt',
  address: 'Venloer Str. 19, 50672 Köln',
  minPp: 9,
  maxPp: 14,
  hours: _hAdeli,
);

final _marketNeumarkt = DemoPlace(
  name: 'Markt der Engel',
  what: const Bilingual(
    'Christmas market on Neumarkt. Free entry; the estimate covers food '
        'and a hot drink.',
    'Weihnachtsmarkt auf dem Neumarkt. Eintritt frei; die Schätzung deckt '
        'Essen und ein Heißgetränk.',
  ),
  area: 'Innenstadt',
  minPp: 6,
  maxPp: 12,
  setting: Setting.outdoor,
  busy: true,
  openFrom: DateTime(2026, 11, 16),
  openUntil: DateTime(2026, 12, 23),
  hours: _hMarketNeumarkt,
);

final _marketCathedral = DemoPlace(
  name: 'Weihnachtsmarkt am Kölner Dom',
  what: const Bilingual(
    'Christmas market at the foot of the cathedral. Free entry; the '
        'estimate covers food and a hot drink.',
    'Weihnachtsmarkt am Fuß des Doms. Eintritt frei; die Schätzung deckt '
        'Essen und ein Heißgetränk.',
  ),
  area: 'Innenstadt',
  minPp: 6,
  maxPp: 12,
  setting: Setting.outdoor,
  busy: true,
  openFrom: DateTime(2026, 11, 16),
  openUntil: DateTime(2026, 12, 23),
  hours: _hMarketCathedral,
);

const _rhineWalk = DemoPlace(
  name: 'Hohenzollernbrücke & Rheinboulevard',
  what: Bilingual(
    'Walk across the bridge to the steps on the far bank, for the view of '
        'the cathedral. Free.',
    'Über die Brücke zu den Stufen am anderen Ufer – mit Blick auf den Dom. '
        'Kostenlos.',
  ),
  area: 'Innenstadt',
  setting: Setting.outdoor,
);

const _belgianQuarter = DemoPlace(
  name: 'Belgisches Viertel',
  what: Bilingual(
    'A stroll past small shops and cafés around Brüsseler Platz. Free.',
    'Bummel vorbei an kleinen Läden und Cafés rund um den Brüsseler Platz. '
        'Kostenlos.',
  ),
  area: 'Belgisches Viertel',
  setting: Setting.outdoor,
);

const _rheinpark = DemoPlace(
  name: 'Rheinpark',
  what: Bilingual(
    'Wide riverside park on the Deutz bank. Free.',
    'Weitläufiger Park am Deutzer Rheinufer. Kostenlos.',
  ),
  area: 'Deutz',
  setting: Setting.outdoor,
);

const _harbourWalk = DemoPlace(
  name: 'Rheinauhafen',
  what: Bilingual(
    'Walk along the old harbour, past the crane-shaped buildings. Free.',
    'Spaziergang durch den alten Hafen, vorbei an den Kranhäusern. '
        'Kostenlos.',
  ),
  area: 'Rheinauhafen',
  setting: Setting.outdoor,
);

// ---- Plans ----------------------------------------------------------------

final demoPlans = <DemoPlan>[
  DemoPlan(
    id: 'arcade',
    title: const Bilingual('Arcade date', 'Arcade-Date'),
    why: const Bilingual(
      'Games you play with your whole body, not on a screen.',
      'Spiele, die du mit dem ganzen Körper spielst – nicht am Bildschirm.',
    ),
    main: _seventhSpace,
    food: _kaffeesaurus,
    between: _belgianQuarter,
    seasonalBetween: _marketNeumarkt,
    interests: const [Interests.gamesTech],
    energy: const {'balanced', 'full_power'},
    caution: const Bilingual(
      'Book a slot at 7th Space ahead.',
      'Slot bei 7th Space vorab buchen.',
    ),
    loud: true,
  ),
  DemoPlan(
    id: 'kart_game',
    title: const Bilingual(
      'Karts inside a video game',
      'Kartfahren im Videospiel',
    ),
    why: const Bilingual(
      'A kart track that plays like a video game. Beginners keep up easily.',
      'Eine Kartbahn, die sich wie ein Videospiel spielt. Auch Einsteiger '
          'halten mit.',
    ),
    main: _battleKart,
    food: _cafeBuur,
    between: _belgianQuarter,
    interests: const [Interests.gamesTech, Interests.sportAction],
    energy: const {'full_power', 'balanced'},
    caution: const Bilingual(
      'Book online, and plan the trip out to Ossendorf.',
      'Online buchen und die Fahrt nach Ossendorf einplanen.',
    ),
    unusual: true,
    loud: true,
  ),
  DemoPlan(
    id: 'boulder',
    title: const Bilingual(
      'Bouldering in the centre',
      'Bouldern in der Innenstadt',
    ),
    seasonalTitle: const Bilingual(
      'Climb and Glühwein',
      'Klettern und Glühwein',
    ),
    why: const Bilingual(
      'Sport that works like a puzzle, with a slow finish afterwards.',
      'Sport, der wie ein Rätsel funktioniert – mit ruhigem Ausklang.',
    ),
    main: _elementBoulders,
    food: _caprista,
    between: _rhineWalk,
    seasonalBetween: _marketCathedral,
    interests: const [Interests.sportAction],
    energy: const {'full_power'},
    caution: const Bilingual(
      'Bring sports clothes.',
      'Sportkleidung mitnehmen.',
    ),
  ),
  DemoPlan(
    id: 'escape',
    title: const Bilingual('Escape together', 'Gemeinsam rauskommen'),
    why: const Bilingual(
      'A puzzle you solve as a team, in VR or in a real room.',
      'Ein Rätsel, das ihr als Team löst – in VR oder im echten Raum.',
    ),
    main: _theChamber,
    food: _adeli,
    between: _belgianQuarter,
    seasonalBetween: _marketNeumarkt,
    interests: const [Interests.gamesTech],
    energy: const {'easy', 'balanced'},
    caution: const Bilingual(
      'Escape games need a booked time slot.',
      'Escape Games brauchen einen gebuchten Termin.',
    ),
  ),
  DemoPlan(
    id: 'kart_classic',
    title: const Bilingual('Full-throttle afternoon', 'Vollgas-Nachmittag'),
    why: const Bilingual(
      'Real karts and real lap times.',
      'Echte Karts und echte Rundenzeiten.',
    ),
    main: _kartcenter,
    food: _cafeLuz,
    between: _belgianQuarter,
    interests: const [Interests.sportAction],
    energy: const {'full_power'},
    caution: const Bilingual(
      'Plan the trip out to Rodenkirchen.',
      'Fahrt nach Rodenkirchen einplanen.',
    ),
    loud: true,
  ),
  DemoPlan(
    id: 'vr_arena',
    title: const Bilingual('VR arena in Mülheim', 'VR-Arena in Mülheim'),
    why: const Bilingual(
      'Step into the game together instead of watching it.',
      'Gemeinsam ins Spiel steigen, statt nur zuzuschauen.',
    ),
    main: _holocafe,
    food: _kaffeesaurus,
    between: _rhineWalk,
    interests: const [Interests.gamesTech],
    caution: const Bilingual(
      'Book ahead. Mülheim is on the other side of the Rhine.',
      'Vorab buchen. Mülheim liegt auf der anderen Rheinseite.',
    ),
    unusual: true,
  ),
  DemoPlan(
    id: 'art',
    title: const Bilingual('Art by the cathedral', 'Kunst am Dom'),
    why: const Bilingual(
      'Big names of modern art, then the best view of the city.',
      'Große Namen der modernen Kunst, danach der beste Blick auf die Stadt.',
    ),
    main: _museumLudwig,
    food: _caprista,
    between: _rhineWalk,
    seasonalBetween: _marketCathedral,
    interests: const [Interests.cultureHistory],
    energy: const {'easy', 'balanced'},
    museum: true,
  ),
  DemoPlan(
    id: 'chocolate',
    title: const Bilingual('Chocolate and harbour', 'Schokolade und Hafen'),
    why: const Bilingual(
      'See how chocolate is made, then walk the old harbour.',
      'Sehen, wie Schokolade entsteht – danach durch den alten Hafen.',
    ),
    main: _chocolateMuseum,
    food: _cafeBuur,
    between: _harbourWalk,
    interests: const [
      Interests.cultureHistory,
      Interests.foodDrinks,
      Interests.makingThings,
    ],
    energy: const {'easy', 'balanced'},
    museum: true,
  ),
  DemoPlan(
    id: 'green',
    title: const Bilingual('A quiet green day', 'Ein ruhiger Tag im Grünen'),
    why: const Bilingual(
      'No queues and no noise: gardens first, the river after.',
      'Keine Schlangen, kein Lärm: erst Gärten, dann der Fluss.',
    ),
    main: _flora,
    food: _kaffeesaurus,
    between: _rheinpark,
    interests: const [Interests.natureQuiet],
    energy: const {'easy'},
    caution: const Bilingual(
      'All outdoors: dress for the weather.',
      'Alles draußen: passend zum Wetter anziehen.',
    ),
    longWalk: true,
  ),
  DemoPlan(
    id: 'stroll',
    title: const Bilingual(
      'Belgian Quarter stroll',
      'Bummel durchs Belgische Viertel',
    ),
    why: const Bilingual(
      'Small shops instead of chains, with a long coffee stop.',
      'Kleine Läden statt Ketten – mit einer langen Kaffeepause.',
    ),
    main: _belgianQuarter,
    food: _caprista,
    between: _rhineWalk,
    seasonalBetween: _marketNeumarkt,
    interests: const [Interests.marketsShopping, Interests.foodDrinks],
    energy: const {'easy'},
    shopping: true,
  ),
  DemoPlan(
    id: 'brunch',
    title: const Bilingual(
      'Long brunch, slow afternoon',
      'Langer Brunch, ruhiger Nachmittag',
    ),
    why: const Bilingual(
      'Start with plates too big to finish, then coffee and cake later.',
      'Erst Teller, die kaum zu schaffen sind – später Kaffee und Kuchen.',
    ),
    main: _cafeBuur,
    mainKind: StopKind.food,
    food: _adeli,
    between: _belgianQuarter,
    interests: const [Interests.foodDrinks],
    energy: const {'easy'},
    startMain: 11 * 60,
    startFood: 15 * 60 + 30,
    startBetween: 13 * 60 + 30,
  ),
  DemoPlan(
    id: 'bar_evening',
    title: const Bilingual(
      'Evening in the Belgian Quarter',
      'Abend im Belgischen Viertel',
    ),
    why: const Bilingual(
      'A café that turns into a bar when it gets dark.',
      'Ein Café, das abends zur Bar wird.',
    ),
    main: _cafeLuz,
    food: _adeli,
    between: _belgianQuarter,
    interests: const [Interests.musicNightlife],
    energy: const {'balanced'},
    nightlife: true,
    startMain: 19 * 60,
    startFood: 16 * 60,
    startBetween: 17 * 60 + 30,
  ),
];
