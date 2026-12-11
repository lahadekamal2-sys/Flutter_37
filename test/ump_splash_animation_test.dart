import 'package:emploi_du_temps/presentation/ump_splash_animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('la séquence complète se termine avant le délai de secours', (
    tester,
  ) async {
    var terminee = false;
    await tester.pumpWidget(
      MaterialApp(home: FsoSplashAnimation(onDone: () => terminee = true)),
    );

    await tester.pump(const Duration(milliseconds: 1700));
    expect(terminee, isTrue);
  });

  testWidgets('affiche l’image fournie comme écran de lancement', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: FsoSplashAnimation(onDone: () {})),
    );

    final image = tester.widget<Image>(
      find.byKey(const ValueKey('splash-opening-image')),
    );
    expect(image.image, isA<AssetImage>());
    expect(
      (image.image as AssetImage).assetName,
      'assets/splash/launch_screen.png',
    );
  });

  testWidgets('un toucher permet de passer immédiatement le splash', (
    tester,
  ) async {
    var terminee = false;
    await tester.pumpWidget(
      MaterialApp(home: FsoSplashAnimation(onDone: () => terminee = true)),
    );

    await tester.tapAt(const Offset(10, 10));
    expect(terminee, isTrue);
  });
}
