import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'damage_engine.dart';
import 'damage_input.dart';
import 'damage_report.dart';
import 'modifier.dart';

/// Expected damage over time while firing continuously at one target: magazines at the effective
/// rate of fire, a reload after each one, and stacking modifiers building up from zero where the
/// catalog gives them a `StackRamp`.
///
/// Every value is an expected value, like the rest of the engine: a shot deals
/// `accuracy × averageHit`, and a ramp counts expected hits, crits and headshots, so stacks can be
/// fractional. A shot's damage is spread evenly over its firing interval, which makes a second
/// of firing deal burst DPS and the long-run average equal sustained DPS.
@immutable
final class DamageTimeline {
  const DamageTimeline({
    required this.target,
    required this.seconds,
    required this.points,
    required this.reloads,
    required this.sustainedDPS,
    required this.rollingWindowSeconds,
    required this.rampingModifiers,
    required this.stacksFullSeconds,
  });

  static const defaultSeconds = 30;

  /// The most shots and reloads one timeline simulates. Real guns stay far below it; an absurd
  /// rate of fire would otherwise stall the caller.
  static const stepLimit = 20000;

  final Target target;
  final int seconds;
  final List<DamageTimelinePoint> points;
  final List<DamageTimelineReload> reloads;

  /// Sustained DPS with every modifier at its selected stacks, as in `DamageReport`.
  final double sustainedDPS;

  /// One magazine cycle (time to empty + reload) at the selected stacks. Once the stacks are
  /// full, the rolling DPS over this window equals `sustainedDPS`.
  final double rollingWindowSeconds;

  /// Modifiers that start at zero stacks and build up.
  final List<ModifierDefinition> rampingModifiers;

  /// Start of the first shot with every ramping modifier at its selected stacks; 0 without
  /// ramps, `null` when the stacks are not full within `seconds`.
  final double? stacksFullSeconds;

  /// Damage dealt over all `seconds`.
  double get totalDamage => points[points.length - 1].cumulativeDamage;

  /// The highest per-second damage or rolling DPS, for scaling a chart.
  double get peakDPS =>
      points.map((point) => _max(point.damage, point.rollingDPS)).fold(0, _max);

  /// The second from which the rolling DPS stays at or above `fraction` of `sustainedDPS` until
  /// the end; `null` when it is still below at the end.
  int? firstSecondHolding(double fraction) {
    final threshold = fraction * sustainedDPS;
    final last = points.lastOrNull;
    if (last == null || !(last.rollingDPS >= threshold)) return null;
    final lastBelow = points.lastWhereOrNull(
      (point) => point.rollingDPS < threshold,
    );
    return (lastBelow?.second ?? 0) + 1;
  }

  @override
  bool operator ==(Object other) =>
      other is DamageTimeline &&
      other.target == target &&
      other.seconds == seconds &&
      const ListEquality<DamageTimelinePoint>().equals(other.points, points) &&
      const ListEquality<DamageTimelineReload>().equals(
        other.reloads,
        reloads,
      ) &&
      other.sustainedDPS == sustainedDPS &&
      other.rollingWindowSeconds == rollingWindowSeconds &&
      const ListEquality<ModifierDefinition>().equals(
        other.rampingModifiers,
        rampingModifiers,
      ) &&
      other.stacksFullSeconds == stacksFullSeconds;

  @override
  int get hashCode => Object.hash(
    target,
    seconds,
    const ListEquality<DamageTimelinePoint>().hash(points),
    const ListEquality<DamageTimelineReload>().hash(reloads),
    sustainedDPS,
    rollingWindowSeconds,
    const ListEquality<ModifierDefinition>().hash(rampingModifiers),
    stacksFullSeconds,
  );
}

/// Swift's `DamageTimeline.Point`.
@immutable
final class DamageTimelinePoint {
  const DamageTimelinePoint({
    required this.second,
    required this.damage,
    required this.rollingDPS,
    required this.cumulativeDamage,
  });

  /// The end of the second this point covers: second 1 covers 0–1 s.
  final int second;

  /// Damage dealt during this second.
  final double damage;

  /// Damage per second over the last `rollingWindowSeconds`, or since the first shot while
  /// the fight is shorter than that.
  final double rollingDPS;

  /// Damage dealt since the first shot.
  final double cumulativeDamage;

  int get id => second;

  @override
  bool operator ==(Object other) =>
      other is DamageTimelinePoint &&
      other.second == second &&
      other.damage == damage &&
      other.rollingDPS == rollingDPS &&
      other.cumulativeDamage == cumulativeDamage;

  @override
  int get hashCode => Object.hash(second, damage, rollingDPS, cumulativeDamage);

  @override
  String toString() =>
      'DamageTimelinePoint(second: $second, damage: $damage, rollingDPS: $rollingDPS, '
      'cumulativeDamage: $cumulativeDamage)';
}

/// Swift's `DamageTimeline.Reload`.
@immutable
final class DamageTimelineReload {
  const DamageTimelineReload({required this.start, required this.end});

  final double start;

  /// Cut off at the end of the timeline.
  final double end;

  @override
  bool operator ==(Object other) =>
      other is DamageTimelineReload && other.start == start && other.end == end;

  @override
  int get hashCode => Object.hash(start, end);

  @override
  String toString() => 'DamageTimelineReload($start–$end)';
}

/// Swift's `TimelineError`. Build one with `TimelineError.invalidInput(issues)` or
/// `TimelineError.tooManySteps(limit:)`; tell them apart with a switch over the subclasses.
@immutable
sealed class TimelineError implements Exception {
  const TimelineError();

  const factory TimelineError.invalidInput(List<InputIssue> issues) =
      InvalidInputTimelineError;

  /// The fight needs more than `DamageTimeline.stepLimit` shots and reloads.
  const factory TimelineError.tooManySteps({required int limit}) =
      TooManyStepsTimelineError;
}

final class InvalidInputTimelineError extends TimelineError {
  const InvalidInputTimelineError(this.issues);

  final List<InputIssue> issues;

  @override
  bool operator ==(Object other) =>
      other is InvalidInputTimelineError &&
      const ListEquality<InputIssue>().equals(other.issues, issues);

  @override
  int get hashCode => const ListEquality<InputIssue>().hash(issues);

  @override
  String toString() => 'TimelineError.invalidInput($issues)';
}

final class TooManyStepsTimelineError extends TimelineError {
  const TooManyStepsTimelineError({required this.limit});

  final int limit;

  @override
  bool operator ==(Object other) =>
      other is TooManyStepsTimelineError && other.limit == limit;

  @override
  int get hashCode => Object.hash(TooManyStepsTimelineError, limit);

  @override
  String toString() => 'TimelineError.tooManySteps(limit: $limit)';
}

/// `DamageEngine.timeline`; lives here like Swift's extension in DamageTimeline.swift.
@internal
DamageTimeline simulateTimeline(
  DamageInput input, {
  required List<ActiveModifier> modifiers,
  required ModelOptions options,
  required Target target,
  required int seconds,
}) {
  if (seconds <= 0) {
    throw ArgumentError.value(
      seconds,
      'seconds',
      'A timeline needs at least one second',
    );
  }
  final issues = input.issues;
  if (issues.isNotEmpty) throw TimelineError.invalidInput(issues);
  final simulation = _TimelineSimulation(
    input: input,
    modifiers: modifiers,
    options: options,
    target: target,
    end: seconds.toDouble(),
  );
  simulation.run();
  return simulation.timeline(seconds);
}

/// Swift's `min` and `max`: `y` only when it is smaller (larger or equal), so ties and signed
/// zeros come out as in the Swift engine.
double _min(double x, double y) => y < x ? y : x;

double _max(double x, double y) => y >= x ? y : x;

final class _Shot {
  const _Shot({required this.start, required this.end, required this.damage});

  final double start;
  final double end;
  final double damage;
}

/// The evaluation at one set of stacks, kept while the stacks do not change.
final class _StackState {
  const _StackState({
    required this.stacks,
    required this.evaluation,
    required this.averageHit,
  });

  final List<double> stacks;
  final Evaluation evaluation;
  final double averageHit;
}

/// Expected number of each `StackRampTrigger` so far.
final class _TriggerCounts {
  double shots = 0;
  double hits = 0;
  double crits = 0;
  double headshots = 0;
  double reloads = 0;
  double reloadedHits = 0;
  double time = 0;
  double firingTime = 0;

  double operator [](StackRampTrigger trigger) => switch (trigger) {
    StackRampTrigger.shot => shots,
    StackRampTrigger.hit => hits,
    StackRampTrigger.crit => crits,
    StackRampTrigger.headshot => headshots,
    StackRampTrigger.reload => reloads,
    StackRampTrigger.reloadedHit => reloadedHits,
    StackRampTrigger.second => time,
    StackRampTrigger.firingSecond => firingTime,
  };
}

final class _TimelineSimulation {
  _TimelineSimulation({
    required this.input,
    required this.modifiers,
    required this.options,
    required this.target,
    required this.end,
  }) : ramps = [
         for (final modifier in modifiers)
           modifier.variant.isStacking && modifier.stacks > 0
               ? modifier.definition.ramp
               : null,
       ];

  final DamageInput input;
  final List<ActiveModifier> modifiers;
  final ModelOptions options;
  final Target target;
  final double end;

  /// Parallel to `modifiers`; `null` where the selected stacks apply from the first shot.
  final List<StackRamp?> ramps;

  final _counts = _TriggerCounts();
  var _steps = 0;
  final _shots = <_Shot>[];
  final _reloads = <DamageTimelineReload>[];
  double? _stacksFullTime;
  _StackState? _cache;

  List<double> get _currentStacks => [
    for (var index = 0; index < modifiers.length; index++)
      _stacks(modifiers[index], ramps[index]),
  ];

  double _stacks(ActiveModifier modifier, StackRamp? ramp) {
    final selected = modifier.stacks.toDouble();
    if (ramp == null) return selected;
    return _min(selected, ramp.amount * _counts[ramp.per]);
  }

  _StackState _state() {
    final stacks = _currentStacks;
    final cache = _cache;
    if (cache != null &&
        const ListEquality<double>().equals(cache.stacks, stacks)) {
      return cache;
    }
    final evaluation = Evaluation(
      input: input,
      modifiers: modifiers,
      options: options,
      stacks: stacks,
    );
    final state = _StackState(
      stacks: stacks,
      evaluation: evaluation,
      averageHit: evaluation.averageHit(target),
    );
    _cache = state;
    return state;
  }

  void run() {
    while (_counts.time < end) {
      // The magazine size is fixed when the magazine is loaded.
      var remaining = _state().evaluation.magazineSize;
      while (remaining > 0 && _counts.time < end) {
        final weight = _min(1, remaining);
        _fire(weight);
        remaining -= weight;
      }
      if (!(_counts.time < end)) return;
      _reload();
    }
  }

  bool get _stacksAreFull {
    final current = _currentStacks;
    for (var index = 0; index < modifiers.length; index++) {
      if (!(current[index] >= modifiers[index].stacks.toDouble())) return false;
    }
    return true;
  }

  /// Fires one shot, or the fraction `weight` of one for the rest of a fractional magazine.
  void _fire(double weight) {
    _countStep();
    if (_stacksFullTime == null && _stacksAreFull) {
      _stacksFullTime = _counts.time;
    }
    final state = _state();
    final evaluation = state.evaluation;
    final duration = weight * 60 / evaluation.rpm;
    final hits = weight * evaluation.accuracy;
    _shots.add(
      _Shot(
        start: _counts.time,
        end: _counts.time + duration,
        damage: hits * state.averageHit,
      ),
    );
    _counts.shots += weight;
    _counts.hits += hits;
    _counts.crits += hits * evaluation.critChance;
    _counts.headshots += hits * evaluation.headshotRate;
    _counts.time += duration;
    _counts.firingTime += duration;
  }

  void _reload() {
    _countStep();
    final duration = _state().evaluation.reloadSeconds;
    // A gun without a reload (Bullet King) keeps firing and never triggers reload stacks.
    if (!(duration > 0)) return;
    _reloads.add(
      DamageTimelineReload(
        start: _counts.time,
        end: _min(_counts.time + duration, end),
      ),
    );
    _counts.time += duration;
    _counts.reloads += 1;
    _counts.reloadedHits = _counts.hits;
  }

  void _countStep() {
    _steps += 1;
    if (_steps > DamageTimeline.stepLimit) {
      throw const TimelineError.tooManySteps(limit: DamageTimeline.stepLimit);
    }
  }

  /// Damage dealt before `time`, with each shot spread over its firing interval.
  double _cumulativeDamage(double time) {
    var total = 0.0;
    for (final shot in _shots) {
      if (!(shot.start < time)) break;
      total += shot.end <= time
          ? shot.damage
          : shot.damage * (time - shot.start) / (shot.end - shot.start);
    }
    return total;
  }

  DamageTimeline timeline(int seconds) {
    final full = Evaluation(
      input: input,
      modifiers: modifiers,
      options: options,
    );
    final window = full.timeToEmptySeconds + full.reloadSeconds;
    final points = <DamageTimelinePoint>[];
    var previous = 0.0;
    for (var second = 1; second <= seconds; second++) {
      final time = second.toDouble();
      final cumulative = _cumulativeDamage(time);
      final rolling = time < window
          ? cumulative / time
          : (cumulative - _cumulativeDamage(time - window)) / window;
      points.add(
        DamageTimelinePoint(
          second: second,
          damage: cumulative - previous,
          rollingDPS: rolling,
          cumulativeDamage: cumulative,
        ),
      );
      previous = cumulative;
    }
    return DamageTimeline(
      target: target,
      seconds: seconds,
      points: List.unmodifiable(points),
      reloads: List.unmodifiable(_reloads),
      sustainedDPS: full.report()[target].sustainedDPS,
      rollingWindowSeconds: window,
      rampingModifiers: List.unmodifiable([
        for (var index = 0; index < modifiers.length; index++)
          if (ramps[index] != null) modifiers[index].definition,
      ]),
      stacksFullSeconds: _stacksFullTime,
    );
  }
}
