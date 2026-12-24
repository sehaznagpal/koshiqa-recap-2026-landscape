import 'package:flutter/material.dart';

/// The colours of one Figma scene mode.
class RecapTheme {
  const RecapTheme({
    required this.sky,
    required this.ink,
    required this.lip,
    required this.label,
    required this.dialog,
    required this.header,
    required this.headerDepth,
    required this.headerShine,
  });

  final List<Color> sky;
  final Color ink, lip, label, dialog, header, headerDepth, headerShine;

  /// A scene with light text is a night one, such as Midnight.
  bool get isNight => ink.computeLuminance() > 0.5;

  /// The top bar's name, count, X and segments.
  Color get bar => isNight ? RecapColors.opaque : RecapColors.navy;

  static RecapTheme lerp(RecapTheme a, RecapTheme b, double t) {
    Color mix(Color x, Color y) => Color.lerp(x, y, t)!;
    return RecapTheme(
      sky: [for (var i = 0; i < a.sky.length; i++) mix(a.sky[i], b.sky[i])],
      ink: mix(a.ink, b.ink),
      lip: mix(a.lip, b.lip),
      label: mix(a.label, b.label),
      dialog: mix(a.dialog, b.dialog),
      header: mix(a.header, b.header),
      headerDepth: mix(a.headerDepth, b.headerDepth),
      headerShine: mix(a.headerShine, b.headerShine),
    );
  }
}

abstract final class RecapColors {
  static const List<double> skyStops = [0, 0.28, 0.54, 0.78, 1];

  static const RecapTheme openSky = RecapTheme(
    sky: [
      Color(0xFF6DB9E2),
      Color(0xFF8FCDEB),
      Color(0xFFBFE6F0),
      Color(0xFFD4EFEE),
      Color(0xFFE9F7EC),
    ],
    ink: Color(0xFF55204F),
    lip: Color(0xFFA986A8),
    label: Color(0xFFFFFFFF),
    dialog: Color(0xFFFFFFFF),
    header: Color(0xFFDB3A2E),
    headerDepth: Color(0xFF55204F),
    headerShine: Color(0xFFF2694F),
  );

  static const RecapTheme spring = RecapTheme(
    sky: [
      Color(0xFFE8925A),
      Color(0xFFF0A869),
      Color(0xFFF7C27C),
      Color(0xFFFBD18B),
      Color(0xFFFFE09A),
    ],
    ink: Color(0xFF6A2A1C),
    lip: Color(0xFFC98A5E),
    label: Color(0xFFFFE9C0),
    dialog: Color(0xFFFFF6E0),
    header: Color(0xFF6A2A1C),
    headerDepth: Color(0xFFC98A5E),
    headerShine: Color(0xFF6A2A1C),
  );

  /// Golden hour, a little deeper for each of its four screens.
  static final List<RecapTheme> golden = [
    for (var step = 0; step < 4; step++)
      RecapTheme(
        sky: [
          for (final colour in const [
            Color(0xFF8E7CC3),
            Color(0xFFB98AC6),
            Color(0xFFE59DB4),
            Color(0xFFF8B79A),
            Color(0xFFFFDDA8),
          ])
            Color.lerp(colour, const Color(0xFF6A3F78), step * 0.07)!,
        ],
        ink: const Color(0xFF43103A),
        lip: const Color(0xFFB9707E),
        label: const Color(0xFFFFE9C9),
        dialog: const Color(0xFFFFF4E0),
        header: const Color(0xFF43103A),
        headerDepth: const Color(0xFFB9707E),
        headerShine: const Color(0xFF43103A),
      ),
  ];

  static const RecapTheme lilac = RecapTheme(
    sky: [
      Color(0xFFC4BCF0),
      Color(0xFFCBC4F2),
      Color(0xFFD3CBF4),
      Color(0xFFDDD2F4),
      Color(0xFFE8DAF2),
    ],
    ink: Color(0xFF340A80),
    lip: Color(0xFF8E83DB),
    label: Color(0xFFCBC4F2),
    dialog: Color(0xFFF6F1FF),
    header: Color(0xFF340A80),
    headerDepth: Color(0xFF8E83DB),
    headerShine: Color(0xFF340A80),
  );

  static const RecapTheme dusk = RecapTheme(
    sky: [
      Color(0xFF4B3B8F),
      Color(0xFF7A55A8),
      Color(0xFFB66DA8),
      Color(0xFFD384A4),
      Color(0xFFF09AA0),
    ],
    ink: Color(0xFFFFFFFF),
    lip: Color(0xFF8E9DE0),
    label: Color(0xFF0F1B4D),
    dialog: Color(0xFF1A2A6B),
    header: Color(0xFFFFFFFF),
    headerDepth: Color(0xFF8E9DE0),
    headerShine: Color(0xFFFFFFFF),
  );

  static const RecapTheme midnight = RecapTheme(
    sky: [
      Color(0xFF0F1B4D),
      Color(0xFF121F59),
      Color(0xFF172868),
      Color(0xFF1F347C),
      Color(0xFF2A4092),
    ],
    ink: Color(0xFFFFFFFF),
    lip: Color(0xFF8E9DE0),
    label: Color(0xFF0F1B4D),
    dialog: Color(0xFF1A2A6B),
    header: Color(0xFFFFFFFF),
    headerDepth: Color(0xFF8E9DE0),
    headerShine: Color(0xFFFFFFFF),
  );

  static const RecapTheme monsoon = RecapTheme(
    sky: [
      Color(0xFF5C87A3),
      Color(0xFF7DA3B6),
      Color(0xFF9DBCC6),
      Color(0xFFBAD1D2),
      Color(0xFFD2E2DC),
    ],
    ink: Color(0xFF0C2230),
    lip: Color(0xFF7F9CA8),
    label: Color(0xFFEAF2F2),
    dialog: Color(0xFFF0F7F7),
    header: Color(0xFF0C2230),
    headerDepth: Color(0xFF7F9CA8),
    headerShine: Color(0xFF0C2230),
  );

  static const RecapTheme autumn = RecapTheme(
    sky: [
      Color(0xFF8FC0D6),
      Color(0xFFB5D0D2),
      Color(0xFFDDDCC4),
      Color(0xFFF5DDAE),
      Color(0xFFFBDCA0),
    ],
    ink: Color(0xFF6A2A1C),
    lip: Color(0xFFC98A5E),
    label: Color(0xFFFFE9C0),
    dialog: Color(0xFFFFF6E0),
    header: Color(0xFF6A2A1C),
    headerDepth: Color(0xFFC98A5E),
    headerShine: Color(0xFF6A2A1C),
  );

  static const RecapTheme winter = RecapTheme(
    sky: [
      Color(0xFF7C9FCC),
      Color(0xFF93B3DA),
      Color(0xFFA8C4E4),
      Color(0xFFB9D1EB),
      Color(0xFFC6DAF0),
    ],
    ink: Color(0xFF2A3A78),
    lip: Color(0xFF93A6D0),
    label: Color(0xFFFFFFFF),
    dialog: Color(0xFFFFFFFF),
    header: Color(0xFF2A3A78),
    headerDepth: Color(0xFF93A6D0),
    headerShine: Color(0xFF2A3A78),
  );

  /// The spring of a date, from Figma's stat text on Spring.
  static const RecapTheme blossom = RecapTheme(
    sky: [
      Color(0xFFB9CBEC),
      Color(0xFFC8D6F0),
      Color(0xFFD6E0F4),
      Color(0xFFEADFF0),
      Color(0xFFF8E0E9),
    ],
    ink: Color(0xFF7A2350),
    lip: Color(0xFFD98BAB),
    label: Color(0xFFFFFFFF),
    dialog: Color(0xFFFFFFFF),
    header: Color(0xFF7A2350),
    headerDepth: Color(0xFFD98BAB),
    headerShine: Color(0xFF7A2350),
  );

  /// The rope bridge.
  static const Color plankLight = Color(0xFFE3A354);
  static const Color plank = Color(0xFFC77A24);
  static const Color plankShade = Color(0xFF9A5718);
  static const Color post = Color(0xFF74401A);
  static const Color bridgeRope = Color(0xFFDFCDB0);

  /// The contest lands and what stands in them.
  static const Color sandGround = Color(0xFFDDB36A);
  static const Color sandLip = Color(0xFFF2D38F);
  static const Color sandFleck = Color(0xFFC4934C);
  static const Color wetGround = Color(0xFF1F5F3A);
  static const Color wetLip = Color(0xFF3F8F4E);
  static const Color wetFleck = Color(0xFF17492D);
  static const Color ochreGround = Color(0xFFB9722C);
  static const Color ochreLip = Color(0xFFDB9A3E);
  static const Color ochreFleck = Color(0xFF945620);
  static const Color farCity = Color(0xFFC3A0C0);
  static const Color sandHill = Color(0xFFE8C996);
  static const Color farHill = Color(0xFF8FB0CC);
  static const Color nearHill = Color(0xFF6F97B4);
  static const Color teaLight = Color(0xFF4FA845);
  static const Color teaDark = Color(0xFF2F7D46);
  static const Color rhino = Color(0xFF55667A);
  static const Color farShape = Color(0xFF4F7F86);
  static const Color sandstoneFar = Color(0xFFD9A071);
  static const Color sandstone = Color(0xFFC07E4C);
  static const Color tiger = Color(0xFFE8791E);
  static const Color tigerStripe = Color(0xFF2B1A12);
  static const Color kettle = Color(0xFF3C4652);
  static const Color kiteRed = Color(0xFFDB3A2E);
  static const Color kiteBlue = Color(0xFF2F7FDB);
  static const Color kiteGold = Color(0xFFF6C945);
  static const Color riverDeep = Color(0xFF2F7FDB);
  static const Color bamboo = Color(0xFFC9B458);
  static const Color bambooDark = Color(0xFF8A7A2E);

  static const Color opaque = Color(0xFFFFFFFF);
  static const Color navy = Color(0xFF15162F);
  static const Color cream = Color(0xFFFFF4E0);
  static const Color paper = Color(0xFFFFF4DF);
  static const Color paperShade = Color(0xFFF2E2C4);
  static const Color dim = Color(0xFF000000);

  /// Rays and accents, one per item.
  static const Color trophyGold = Color(0xFFF6C945);
  static const Color starYellow = Color(0xFFFFDC7C);
  static const Color boomerangOrange = Color(0xFFF3A23C);
  static const Color crownPink = Color(0xFFF9A9C8);

  /// The depth under each item's name.
  static const Color trophyDeep = Color(0xFFB45F06);
  static const Color starDeep = Color(0xFF9A5B00);
  static const Color boomerangDeep = Color(0xFFB23A0E);
  static const Color crownDeep = Color(0xFFB12D63);
  static const Color boltGold = Color(0xFFF6C945);
  static const Color boltDeep = Color(0xFF9A5B00);
  static const Color flameOrange = Color(0xFFF3793C);
  static const Color flameDeep = Color(0xFFB8310E);
  static const Color bandageTan = Color(0xFFF2B98B);
  static const Color bandageDeep = Color(0xFF9C4A34);
  static const Color clockCoral = Color(0xFFF2694F);
  static const Color clockDeep = Color(0xFFB23020);
  static const Color bingoTeal = Color(0xFF5CC9B8);
  static const Color bingoDeep = Color(0xFF17705F);
  static const Color gloveRed = Color(0xFFE5484D);
  static const Color gloveDeep = Color(0xFF9E1B2A);
  static const Color whistleBlue = Color(0xFF6CA8F0);
  static const Color whistleDeep = Color(0xFF2456A8);
  static const Color packGreen = Color(0xFF8CC63F);
  static const Color packDeep = Color(0xFF3F7A1E);

  static const Color torchAmber = Color(0xFFFFA63D);
  static const Color torchDeep = Color(0xFFB4520A);
  static const Color seedGreen = Color(0xFF86C440);
  static const Color seedDeep = Color(0xFF3B6E1C);
  static const Color lantern = Color(0xFFFFC86B);
  static const Color firefly = Color(0xFFF4F59A);
  static const Color lanternCream = Color(0xFFFFF0D0);
  static const Color lanternOrange = Color(0xFFF3923C);
  static const Color lanternRim = Color(0xFFC75A1C);
  static const Color nightTree = Color(0xFF0B1338);

  /// The cloud bars: Lilac's dark purple.
  static const Color barPurple = Color(0xFF340A80);
  static const Color clear = Color(0x00000000);
  static const Color consoleOuter = Color(0xFF0E0F11);
  static const Color background = Color(0xFF6CB2DB);
  static const Color shimmerBase = Color(0xFF8CC9E8);
  static const Color shimmerHighlight = Color(0xFFC0E4F3);

  /// Still used by the loading and message views.
  static const Color ink = Color(0xFF55204F);
  static const Color button = Color(0xFF55204F);
  static const Color buttonLabel = Color(0xFFFFFFFF);
}
