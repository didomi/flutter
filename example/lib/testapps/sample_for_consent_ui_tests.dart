import 'package:didomi_sdk_example/widgets/initialize_manual_consent_ui.dart';
import 'package:didomi_sdk_example/widgets/setup_ui.dart';
import 'package:didomi_sdk_example/widgets/show_consent_ui.dart';
import 'package:didomi_sdk_example/widgets/show_hide_notice.dart';
import 'package:flutter/material.dart';

void main() => runApp(SampleForConsentUITestsApp());

class SampleForConsentUITestsApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: "Consent UI Tests",
        home: HomePage(),
      );
}

class HomePage extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
        child: ListView(
          key: Key("components_list"),
          children: [
            InitializeManualConsentUI(),
            SetupUI(),
            ShowHideNotice(),
            ShowConsentUI(),
          ],
        ),
      );
}
