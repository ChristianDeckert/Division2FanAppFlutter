import '../../core/l10n/l10n.dart';
import 'stats_scan.dart';
import 'stats_text_recognizer.dart';

extension StatsScanFailureDisplay on StatsScanFailure {
  String message(AppLocalizations l10n) => switch (this) {
    StatsScanFailure.unreadableImage => l10n.thisImageCouldnTBeOpenedTry,
    StatsScanFailure.recognitionFailed => l10n.textRecognitionFailedTryAgain,
    StatsScanFailure.noText => l10n.noTextFoundUseASharpScreenshot,
    StatsScanFailure.noValues => l10n.noWeaponStatsValuesFoundMakeSure,
    StatsScanFailure.cameraDenied => l10n.cameraAccessIsOffAllowItIn,
    StatsScanFailure.cameraUnavailable => l10n.theCameraCanTScanRightNow,
  };
}

extension StatsScanIssueDisplay on StatsScanIssue {
  String message(AppLocalizations l10n) => switch (this) {
    StatsScanIssue.partlyReadableLabel => l10n.theLabelWasOnlyPartlyReadable,
    StatsScanIssue.unclearLabel => l10n.theLabelCouldBelongToAnotherStat,
    StatsScanIssue.largestNumber => l10n.noLabelNextToItThisIs,
    StatsScanIssue.severalValues => l10n.foundMoreThanOneValuePickThe,
  };
}
