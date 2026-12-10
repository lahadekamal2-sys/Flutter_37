import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:emploi_du_temps/presentation/ajouter_seance_screen.dart';
import 'package:emploi_du_temps/presentation/langues.dart';

void main() {
  testWidgets('Le formulaire de séance est traduit en anglais', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LangueCourante(
          langue: Langue.anglais,
          child: const AjouterSeanceScreen(),
        ),
      ),
    );

    expect(find.text('Add a session'), findsOneWidget);
    expect(find.text('Day'), findsOneWidget);
    expect(find.text('Session type'), findsOneWidget);
    expect(find.text('Lecture (CM)'), findsOneWidget);
    expect(find.text('Subject'), findsOneWidget);
    expect(find.text('Teacher'), findsOneWidget);
    expect(find.text('Time'), findsOneWidget);
    expect(find.text('Room'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('This field is required'), findsNWidgets(3));
  });

  testWidgets('Le formulaire de séance est traduit en arabe', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LangueCourante(
          langue: Langue.arabe,
          child: const AjouterSeanceScreen(),
        ),
      ),
    );

    expect(find.text('إضافة حصة'), findsOneWidget);
    expect(find.text('نوع الحصة'), findsOneWidget);
    expect(find.text('المادة'), findsOneWidget);
    expect(find.text('الأستاذ'), findsOneWidget);
    expect(find.text('التوقيت'), findsOneWidget);
    expect(find.text('القاعة'), findsOneWidget);
    expect(find.text('حفظ'), findsOneWidget);
  });
}
