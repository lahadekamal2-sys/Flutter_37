import 'package:material_ui/material_ui.dart';

import '../domain/entities/seance.dart';
import '../domain/entities/selection.dart';
import '../domain/regles/regles_planning.dart';
import '../domain/regles/regles_validation.dart';
import 'langues.dart';

class AjouterSeanceScreen extends StatefulWidget {
  const AjouterSeanceScreen({super.key, this.seanceInitiale, this.selection});

  final MapEntry<int, Seance>? seanceInitiale;
  final Selection? selection;

  @override
  State<AjouterSeanceScreen> createState() => _AjouterSeanceScreenState();
}

class _AjouterSeanceScreenState extends State<AjouterSeanceScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _matiereController;
  late final TextEditingController _enseignantController;
  late final TextEditingController _salleController;

  static const _types = {
    'CM': 'Cours magistral (CM)',
    'Cours': 'Cours',
    'TD': 'Travaux dirigés (TD)',
    'TP': 'Travaux pratiques (TP)',
  };

  late int _jourIndex;
  late String _type;
  late String _horaire;
  late bool _estimee;

  /// Les horaires proposés, plus celui de la séance modifiée s'il diffère.
  List<String> get _horaires => <String>{
    ...creneauxProposes,
    ?widget.seanceInitiale?.value.horaire,
  }.toList()..sort();

  @override
  void initState() {
    super.initState();
    final initiale = widget.seanceInitiale;

    _matiereController = TextEditingController(text: initiale?.value.matiere);
    _enseignantController = TextEditingController(
      text: initiale?.value.enseignant,
    );
    _salleController = TextEditingController(text: initiale?.value.salle);

    _jourIndex =
        initiale?.key ??
        (DateTime.now().weekday <= joursSemaine.length
            ? DateTime.now().weekday - 1
            : 0);

    _type = initiale?.value.type ?? _types.keys.first;
    _horaire = initiale?.value.horaire ?? creneauxProposes.first;
    _estimee = initiale?.value.estimee ?? false;
  }

  @override
  void dispose() {
    _matiereController.dispose();
    _enseignantController.dispose();
    _salleController.dispose();
    super.dispose();
  }

  void _enregistrer() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final ancienne = widget.seanceInitiale?.value;
    final nouvelleSalle = _salleController.text.trim();

    final seance = Seance(
      id: ancienne?.id,
      filiere: ancienne?.filiere ?? widget.selection?.filiere ?? '',
      semestre: ancienne?.semestre ?? widget.selection?.semestre ?? '',
      groupe: ancienne?.groupe ?? widget.selection?.groupe ?? '',
      jour: _jourIndex,
      date: ancienne?.date,
      type: _type,
      matiere: _matiereController.text.trim(),
      enseignant: _enseignantController.text.trim(),
      horaire: _horaire,
      salle: nouvelleSalle,
      ancienneSalle: ancienneSalleApresModification(ancienne, nouvelleSalle),
      estimee: _estimee,
    );

    Navigator.of(context).pop(MapEntry(_jourIndex, seance));
  }

  String? _champObligatoire(String? valeur) {
    if (!champObligatoireValide(valeur)) {
      return t(context, 'Ce champ est obligatoire');
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.seanceInitiale == null
              ? t(context, 'Ajouter une séance')
              : t(context, 'Modifier une séance'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _jourIndex,
              decoration: InputDecoration(labelText: t(context, 'Jour')),
              items: List.generate(
                joursSemaine.length,
                (index) => DropdownMenuItem(
                  value: index,
                  child: Text(t(context, joursSemaine[index])),
                ),
              ),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _jourIndex = value);
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: InputDecoration(
                labelText: t(context, 'Type de séance'),
              ),
              items: _types.entries
                  .map(
                    (type) => DropdownMenuItem(
                      value: type.key,
                      child: Text(t(context, type.value)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _type = value);
                }
              },
            ),
            const SizedBox(height: 12),
            _champTexte(
              controller: _matiereController,
              label: t(context, 'Matière'),
              validator: _champObligatoire,
            ),
            const SizedBox(height: 12),
            _champTexte(
              controller: _enseignantController,
              label: t(context, 'Enseignant'),
              validator: _champObligatoire,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _horaire,
              decoration: InputDecoration(labelText: t(context, 'Horaire')),
              validator: (value) {
                if (!heureFinApresDebut(value ?? '')) {
                  return t(context, 'Horaire invalide');
                }
                return null;
              },
              items: _horaires
                  .map(
                    (creneau) => DropdownMenuItem(
                      value: creneau,
                      child: Text(formaterHoraire(creneau)),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _horaire = value);
                }
              },
            ),
            const SizedBox(height: 12),
            _champTexte(
              controller: _salleController,
              label: t(context, 'Salle'),
              validator: _champObligatoire,
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _estimee,
              title: Text(t(context, 'Brouillon estimé')),
              subtitle: Text(
                t(
                  context,
                  'Les rappels restent désactivés jusqu’à confirmation.',
                ),
              ),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _estimee = value);
                }
              },
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _enregistrer,
              child: Text(
                widget.seanceInitiale == null
                    ? t(context, 'Enregistrer')
                    : t(context, 'Enregistrer les modifications'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _champTexte({
    required TextEditingController controller,
    required String label,
    required String? Function(String?) validator,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      validator: validator,
    );
  }
}
