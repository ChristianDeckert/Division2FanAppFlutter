import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The collapsible result panels of the calculator.
enum CalculatorPanel { whyThisNumber, allTargets }

/// The open panels. Held outside the panels so switching between one and two columns, which
/// rebuilds them, leaves them as they were.
class CalculatorPanels extends Notifier<Set<CalculatorPanel>> {
  @override
  Set<CalculatorPanel> build() => const {};

  void setExpanded(CalculatorPanel panel, {required bool isExpanded}) {
    state = Set.unmodifiable(isExpanded ? {...state, panel} : ({...state}..remove(panel)));
  }
}

final calculatorPanelsProvider =
    NotifierProvider<CalculatorPanels, Set<CalculatorPanel>>(CalculatorPanels.new);
