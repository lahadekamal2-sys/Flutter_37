import 'package:emploi_du_temps/data/shared_preferences_repository.dart';
import 'package:emploi_du_temps/domain/entities/selection.dart';
import 'package:emploi_du_temps/domain/repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'filiere': 'IA',
      'semestre': 'S5',
      'groupe': 'G1',
    });
  });

  test(
    'Lit l’ancienne sélection et enregistre la nouvelle en une écriture',
    () async {
      const ancienne = Selection(filiere: 'IA', semestre: 'S5', groupe: 'G1');
      const nouvelle = Selection(filiere: 'GI', semestre: 'S3', groupe: 'G2');
      const repository = SharedPreferencesRepository();

      expect((await repository.chargerReglages()).selection, ancienne);

      await repository.sauvegarderSelection(nouvelle);

      expect((await repository.chargerReglages()).selection, nouvelle);
    },
  );

  test('Refuse une avance de rappel non prise en charge', () async {
    const repository = SharedPreferencesRepository();

    await expectLater(
      repository.sauvegarderRappelMinutes(10),
      throwsArgumentError,
    );
  });

  test('Persiste la mémorisation du profil et le thème automatique', () async {
    const repository = SharedPreferencesRepository();

    await repository.sauvegarderProfilMemorise(true);
    await repository.sauvegarderPreferenceTheme(ThemePreference.automatique);

    final reglages = await repository.chargerReglages();
    expect(reglages.profilMemorise, isTrue);
    expect(reglages.themePreference, ThemePreference.automatique);
  });
}
