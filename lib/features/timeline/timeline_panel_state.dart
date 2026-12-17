import 'package:damage_engine/damage_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the "DPS over time" panel is open and which duration it shows. Kept outside the
/// widget so both survive the calculator switching between one and two columns.
final timelinePanelProvider = NotifierProvider<TimelinePanel, ({bool isExpanded, int seconds})>(TimelinePanel.new);

class TimelinePanel extends Notifier<({bool isExpanded, int seconds})> {
  static const durations = [15, DamageTimeline.defaultSeconds, 60];

  @override
  ({bool isExpanded, int seconds}) build() => (isExpanded: false, seconds: DamageTimeline.defaultSeconds);

  void setExpanded(bool isExpanded) => state = (isExpanded: isExpanded, seconds: state.seconds);

  void setSeconds(int seconds) => state = (isExpanded: state.isExpanded, seconds: seconds);
}
