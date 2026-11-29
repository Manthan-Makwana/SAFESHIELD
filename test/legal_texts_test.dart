import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeshield/core/constants/legal_config.dart';
import 'package:safeshield/core/constants/legal_privacy_sections.dart';
import 'package:safeshield/core/constants/legal_specialized_sections.dart';
import 'package:safeshield/core/constants/legal_terms_sections.dart';
import 'package:safeshield/core/constants/legal_texts.dart';
import 'package:safeshield/presentation/providers/app_providers.dart';
import 'package:safeshield/presentation/screens/legal_info_screen.dart';
import 'widget_test.dart';

void main() {
  test('privacy policy (34 sections), terms (44 sections), and specialized docs are complete', () {
    expect(LegalPrivacySections.sections.length, 34);
    expect(LegalTermsSections.sections.length, 44);
    expect(LegalSpecializedDocs.allSpecialized.length, 7);
    expect(LegalTexts.privacyPolicy, contains('PBKDF2WithHmacSHA256'));
    expect(LegalTexts.privacyPolicy, contains('10.111.222.2'));
    expect(LegalTexts.privacyPolicy, contains('DPDP'));
    expect(LegalTexts.termsAndConditions, contains('Strict Mode PIN'));
    expect(LegalConfig.privacyPolicyVersion, '2.2');
  });

  testWidgets('LegalInfoScreen renders hub, privacy search, terms, and consent view', (tester) async {
    final db = InMemoryAppDatabase();
    final bridge = FakeVpnBridge();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          vpnBridgeProvider.overrideWithValue(bridge),
        ],
        child: const MaterialApp(
          home: LegalInfoScreen(section: 'privacy'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('1. Introduction'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'PBKDF2WithHmacSHA256');
    await tester.pump();
    expect(find.text('22. Data Security Measures'), findsOneWidget);
    expect(find.text('1. Introduction'), findsNothing);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          vpnBridgeProvider.overrideWithValue(bridge),
        ],
        child: const MaterialApp(
          home: LegalInfoScreen(section: 'terms'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Terms & Conditions'), findsOneWidget);
    expect(find.text('1. Introduction'), findsWidgets);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          vpnBridgeProvider.overrideWithValue(bridge),
        ],
        child: const MaterialApp(
          home: LegalInfoScreen(section: 'hub'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Legal & Privacy Center'), findsOneWidget);
    expect(find.text('VPN Usage & Network Filtering Disclosure'), findsOneWidget);
    expect(find.text('Acceptable Use Policy'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Data Retention & Deletion Policy'), 200);
    expect(find.text('Data Retention & Deletion Policy'), findsOneWidget);

    bridge.dispose();
  });
}
