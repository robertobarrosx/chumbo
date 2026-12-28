part of 'choreography.dart';

/// What nobody sees who has not beaten the house at the bottom of its cellar: the night
/// ends. `docs/FOLHINHA.md`, section 2.
extension DawnScenes on Choreography {
  Future<void> dawnBreaks() async {
    await houseOver(true);
    await s.run(3, (v) => s.dawn = v);
  }
}
