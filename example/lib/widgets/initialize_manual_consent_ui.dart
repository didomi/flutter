import 'dart:async';
import 'dart:io';

import 'package:didomi_sdk/didomi_sdk.dart';
import 'package:didomi_sdk/parameters/didomi_initialize_parameters.dart';
import 'package:didomi_sdk_example/widgets/base_sample_widget_state.dart';
import 'package:flutter/material.dart';

/// Widget to call DidomiSdk.initialize in manual consent UI mode (handleConsentUIAutomatically = false),
/// with a local configuration using the Web SDK UI (required on Android)
class InitializeManualConsentUI extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _InitializeManualConsentUIState();
}

class _InitializeManualConsentUIState extends BaseSampleWidgetState<InitializeManualConsentUI> {
  @override
  String getButtonName() => "Initialize (manual consent UI)";

  @override
  String getActionId() => "initializeManualConsentUI";

  @override
  Future<String> callDidomiPlugin() async {
    await DidomiSdk.initializeWithParameters(DidomiInitializeParameters(
        apiKey: "9bf8a7e4-db9a-4ff2-a45c-ab7d2b6eadba",
        localConfigurationPath: Platform.isIOS ? "didomi_config_widgets" : "didomi_config_widgets.json",
        // ignore: deprecated_member_use
        disableDidomiRemoteConfig: true,
        handleConsentUIAutomatically: false));
    return "OK";
  }
}
