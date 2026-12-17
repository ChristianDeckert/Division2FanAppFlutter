import 'package:damage_engine/damage_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/hud_theme.dart';

extension TargetStyle on Target {
  IconData get icon => switch (layer) {
        Layer.armor => Icons.shield,
        Layer.health => Icons.favorite,
        null => Icons.pie_chart,
      };

  Color get accent => switch (layer) {
        Layer.armor => Hud.armorAccent,
        Layer.health => Hud.healthAccent,
        null => Hud.orange,
      };
}
