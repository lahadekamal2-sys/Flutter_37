import 'package:emploi_du_temps/presentation/selection_screen.dart'
    show libelleFiliere;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('un libellé de filière répété est affiché une seule fois', () {
    expect(libelleFiliere('BG-Géologie BG-Géologie'), 'BG-Géologie');
  });

  test('les détails de sélection ne sont pas répétés dans le libellé', () {
    expect(
      libelleFiliere('IA — Intelligence artificielle S5 G1'),
      'IA — Intelligence artificielle',
    );
  });
}
