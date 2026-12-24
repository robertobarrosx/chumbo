part of 'director.dart';

/// What a match may be worth, while both people make up their minds.
class StakeView {
  /// Endings of [Rotulo.quemPerderDeve]. The last one is nothing at all.
  final List<String> options;

  /// The first of the [options] is already owed by one of the two.
  final bool again;

  /// The line each person has marked.
  final picks = <int?>[null, null];

  /// How long both have wanted the same line, 0..1.
  double agreed = 0;
  StakeView(this.options, {this.again = false});

  int? get common => picks[0] == picks[1] ? picks[0] : null;
}

/// Who loses owes something real (`docs/CARTAS.md`, section 3). It is worth
/// whatever both of them have marked, face to face.
mixin Stakes on Core {
  StakeView? staking;
  Completer<void>? _struck;

  /// What whoever loses this match will owe, and what came of it in the end.
  String? worth;
  Owed? Function()? owed;

  static const _agreeSeconds = 1.0;

  Future<void> agreeStake(StakeView v) async {
    final done = _struck = Completer<void>();
    show.lampTo(t: .5);
    set(() => staking = v);
    audio.play('paper_unfold', rate: 1.15);
    await done.future;
    final pick = v.common!, nothing = pick == v.options.length - 1;
    worth = nothing ? null : v.options[pick];
    audio.play(nothing ? 'ui_back' : 'stamp');
    hap.clunk();
    stage.trauma = max(stage.trauma, nothing ? .1 : .3);
    await stage.wait(nothing ? .35 : .9);
    set(() => staking = null);
    if (!nothing) speak(voice.fiado(v.again && pick == 0 ? Fala.fiadoDobro : Fala.fiadoAnotado), hold: 1.8);
  }

  /// [p] marks a line, or changes their mind.
  void pickStake(int p, int line) {
    final v = staking;
    if (v == null || paused || v.agreed >= 1 || v.picks[p] == line) return;
    set(() {
      v
        ..picks[p] = line
        ..agreed = 0;
    });
    audio.play(v.common == null ? 'ui_press' : 'pen_sign', vol: .8);
    hap.tap();
  }

  @override
  void contesting(double dt) {
    super.contesting(dt);
    final v = staking;
    if (v == null || v.common == null || v.agreed >= 1) return;
    set(() => v.agreed = min(1, v.agreed + dt / _agreeSeconds));
    if (v.agreed >= 1) _struck!.complete();
  }
}
