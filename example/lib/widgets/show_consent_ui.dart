import 'dart:async';

import 'package:didomi_sdk/didomi_sdk.dart';
import 'package:didomi_sdk_example/widgets/base_sample_widget_state.dart';
import 'package:flutter/material.dart';

/// Widget to call DidomiSdk.showConsentUI (manual consent UI mode)
class ShowConsentUI extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _ShowConsentUIState();
}

class _ShowConsentUIState extends BaseSampleWidgetState<ShowConsentUI> {
  @override
  String getButtonName() => "Show consent UI";

  @override
  String getActionId() => "showConsentUI";

  @override
  Future<String> callDidomiPlugin() async {
    await DidomiSdk.showConsentUI();
    return "OK";
  }
}
