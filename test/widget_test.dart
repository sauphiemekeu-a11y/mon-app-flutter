import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Import "package" (recommandé) plutôt que relatif, plus fiable
import 'package:supermarket_app/main.dart';

void main() {
  testWidgets('Test de démarrage de l\'application', (WidgetTester tester) async {
    // ⚠️ Ce test basique nécessite que Firebase soit déjà initialisé,
    // ce qui n'est pas le cas dans un test unitaire classique.
    // Pour l'instant, on se contente de vérifier que l'app se compile
    // et démarre sans planter dès qu'un vrai environnement Firebase
    // (ou un mock) est disponible.

    await tester.pumpWidget(const SupermarketApp());

    // L'app affiche soit un écran de chargement (CircularProgressIndicator),
    // soit l'écran de connexion, selon l'état d'authentification.
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}