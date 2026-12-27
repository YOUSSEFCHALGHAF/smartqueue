import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smartqueue_mobile/providers/auth_provider.dart';
import 'package:smartqueue_mobile/widgets/boutons_sociaux.dart';

void main() {
  testWidgets('affiche les boutons Google et Facebook, actifs', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: BoutonsSociaux())),
        ),
      ),
    );

    expect(find.text('Continuer avec Google'), findsOneWidget);
    expect(find.text('Continuer avec Facebook'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    final boutons = tester.widgetList<OutlinedButton>(find.byType(OutlinedButton));
    expect(boutons.length, 2);
    expect(boutons.every((b) => b.onPressed != null), isTrue);
  });
}