import 'package:didomi_sdk/didomi_sdk.dart';
import 'package:didomi_sdk/events/event_listener.dart';
import 'package:didomi_sdk_example/testapps/sample_for_consent_ui_tests.dart' as app;
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'util/assertion_helper.dart';
import 'util/constants.dart';
import 'util/initialize_helper.dart';

/// The SDK is initialized in manual consent UI mode (handleConsentUIAutomatically = false) with a local
/// configuration using the Web SDK UI (didomi_config_widgets.json), loaded from the network.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // The Web SDK is loaded from the network, hence the extended timeout
  const consentUIEventTimeout = Duration(seconds: 20);

  final initializeBtnFinder = find.byKey(Key("initializeManualConsentUI"));
  final setupUIBtnFinder = find.byKey(Key("setupUI"));
  final showNoticeBtnFinder = find.byKey(Key("showNotice"));
  final showConsentUIBtnFinder = find.byKey(Key("showConsentUI"));

  bool isError = false;
  bool isReady = false;
  int consentUIReadyCount = 0;
  int consentUIFinishedCount = 0;
  bool noticeWasHidden = false;

  final listener = EventListener();
  listener.onError = (String message) {
    isError = true;
  };
  listener.onReady = () {
    isReady = true;
  };
  listener.onConsentUIReady = () {
    consentUIReadyCount++;
  };
  listener.onConsentUIFinished = () {
    consentUIFinishedCount++;
  };
  listener.onHideNotice = () {
    noticeWasHidden = true;
  };

  DidomiSdk.addEventListener(listener);

  /// Wait until [condition] is true, or fail after [consentUIEventTimeout]
  Future<void> waitFor(WidgetTester tester, bool Function() condition, String reason) async {
    final startTime = DateTime.now();
    await tester.runAsync(() async {
      while (!condition() && DateTime.now().difference(startTime) < consentUIEventTimeout) {
        await Future.delayed(Duration(milliseconds: 100));
      }
    });
    await tester.pumpAndSettle();
    expect(condition(), isTrue, reason: reason);
  }

  group("Manual consent UI", () {
    testWidgets("Show consent UI without pending consent UI", (WidgetTester tester) async {
      // Start app
      app.main();
      await tester.pumpAndSettle();

      expect(isReady, isFalse);

      // No consent UI is pending: the call does nothing
      await tester.tap(showConsentUIBtnFinder);
      await tester.pumpAndSettle();
      assertNativeMessage("showConsentUI", okMessage);

      expect(consentUIReadyCount, 0);
      expect(consentUIFinishedCount, 0);
      expect(isError, isFalse);
    });

    testWidgets("Show then hide the consent UI", (WidgetTester tester) async {
      // Start app
      app.main();
      await tester.pumpAndSettle();

      await InitializeHelper.initialize(tester, initializeBtnFinder, isReady: () => isReady);
      assertNativeMessage("initializeManualConsentUI", okMessage);
      expect(isError, isFalse);

      // iOS requires setupUI for the container view controller
      await tester.tap(setupUIBtnFinder);
      await tester.pumpAndSettle();

      // In manual mode, the SDK does not display the notice: it triggers onConsentUIReady instead
      await tester.tap(showNoticeBtnFinder);
      await tester.pumpAndSettle();
      await waitFor(tester, () => consentUIReadyCount > 0, "onConsentUIReady event was not received");
      expect(consentUIFinishedCount, 0);

      // Display the pending consent UI
      await tester.tap(showConsentUIBtnFinder);
      await tester.pumpAndSettle();
      assertNativeMessage("showConsentUI", okMessage);
      expect(await DidomiSdk.isNoticeVisible, isTrue);

      // Hiding the notice ends the consent UI session
      await DidomiSdk.hideNotice();
      await waitFor(tester, () => consentUIFinishedCount > 0, "onConsentUIFinished event was not received");
      expect(noticeWasHidden, isTrue);

      // The consent UI was removed: showing it again does nothing
      await tester.tap(showConsentUIBtnFinder);
      await tester.pumpAndSettle();
      assertNativeMessage("showConsentUI", okMessage);
      expect(isError, isFalse);
    });
  });
}
