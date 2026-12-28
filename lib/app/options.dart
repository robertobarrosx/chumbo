import '../game/ledger.dart';

/// Everything the options screen can change.
class OptionsData {
  final bool sound, music, haptics;

  /// Lines of the narrator.
  final bool voice;

  /// Camera shake, and full strength flashes.
  final bool shake, flashes;

  /// First tap aims, second one fires, instead of holding.
  final bool tapToArm;

  /// The bottle decides who starts, instead of the reflexes.
  final bool byLuck;

  /// The count of the load stays in sight.
  final bool alwaysCount;

  /// By person: the peephole on the left.
  final List<bool> leftHanded;

  /// What the letters bring, all at once, and a law with every load of the
  /// plain tables.
  final bool openDrawer, lawful;

  /// How much brighter than a bar at night the table is, up to
  /// [Ledger.brightest].
  final int light;

  const OptionsData({
    this.sound = true,
    this.music = true,
    this.haptics = true,
    this.voice = true,
    this.shake = true,
    this.flashes = true,
    this.tapToArm = false,
    this.byLuck = false,
    this.alwaysCount = false,
    this.leftHanded = const [false, false],
    this.openDrawer = false,
    this.lawful = false,
    this.light = 0,
  });

  OptionsData copyWith({bool? sound, bool? music, bool? haptics, bool? voice, bool? shake, bool? flashes, bool? tapToArm, bool? byLuck, bool? alwaysCount, List<bool>? leftHanded, bool? openDrawer, bool? lawful, int? light}) => OptionsData(
    sound: sound ?? this.sound,
    music: music ?? this.music,
    haptics: haptics ?? this.haptics,
    voice: voice ?? this.voice,
    shake: shake ?? this.shake,
    flashes: flashes ?? this.flashes,
    tapToArm: tapToArm ?? this.tapToArm,
    byLuck: byLuck ?? this.byLuck,
    alwaysCount: alwaysCount ?? this.alwaysCount,
    leftHanded: leftHanded ?? this.leftHanded,
    openDrawer: openDrawer ?? this.openDrawer,
    lawful: lawful ?? this.lawful,
    light: light ?? this.light,
  );

  factory OptionsData.of(Ledger l) => OptionsData(
    sound: l[Option.sound],
    music: l[Option.music],
    haptics: l[Option.vibration],
    voice: l[Option.voice],
    shake: l[Option.shake],
    flashes: l[Option.flashes],
    tapToArm: l[Option.tapToShoot],
    byLuck: l[Option.luck],
    alwaysCount: l[Option.alwaysCount],
    leftHanded: [l[Option.lefty0], l[Option.lefty1]],
    openDrawer: l[Option.openDrawer],
    lawful: l[Option.lawful],
    light: l.light,
  );

  void saveTo(Ledger l) {
    for (final (o, on) in [
      (Option.sound, sound),
      (Option.music, music),
      (Option.vibration, haptics),
      (Option.voice, voice),
      (Option.shake, shake),
      (Option.flashes, flashes),
      (Option.tapToShoot, tapToArm),
      (Option.luck, byLuck),
      (Option.alwaysCount, alwaysCount),
      (Option.lefty0, leftHanded[0]),
      (Option.lefty1, leftHanded[1]),
      (Option.openDrawer, openDrawer),
      (Option.lawful, lawful),
    ]) {
      if (l[o] != on) l[o] = on;
    }
    if (l.light != light) l.light = light;
  }
}
