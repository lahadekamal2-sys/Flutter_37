import 'package:flutter/material.dart';

import '../data/donnees_exemple_planning.dart';
import '../models/seance.dart';

class AjouterSeanceScreen extends StatefulWidget {
  const AjouterSeanceScreen({super.key, this.seanceInitiale});

  final MapEntry<int, Seance>? seanceInitiale;

  @override
  State<AjouterSeanceScreen> createState() => _AjouterSeanceScreenState();
}

class _AjouterSeanceScreenState extends State<AjouterSeanceScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _matiereController;
  late final TextEditingController _enseignantController;
  late final TextEditingController _salleController;

  static const _jours = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];
  static const _types = {
    'CM': 'Cours magistral (CM)',
    'Cours': 'Cours',
    'TD': 'Travaux dirigés (TD)',
    'TP': 'Travaux pratiques (TP)',
  };
  late int _jourIndex;
  late String _type;
  late String _horaire;

  List<String> get _horaires {
    final horaires = <String>{
      ...DonneesExemplePlanning.creneaux,
      '08:00 - 09:00',
      '09:00 - 10:00',
      '09:00 - 12:00',
      '10:00 - 11:00',
      '10:00 - 12:00',
      '10:00 - 13:00',
      '12:00 - 13:00',
      '12:00 - 14:00',
      '14:00 - 15:00',
      '14:00 - 16:00',
      '15:00 - 17:00',
      '16:00 - 17:00',
      '16:00 - 18:00',
      '17:00 - 19:00',
      '18:00 - 19:00',
    }.toList()
      ..sort();
    final horaireInitial = widget.seanceInitiale?.value.horaire;
    if (horaireInitial != null) {
      horaires.add(horaireInitial);
      horaires.sort();
    }
    return horaires;
  }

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
        (DateTime.now().weekday <= 5 ? DateTime.now().weekday - 1 : 0);
    _type = initiale?.value.type ?? _types.keys.first;
    _horaire = initiale?.value.horaire ?? DonneesExemplePlanning.creneaux.first;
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
      type: _type,
      matiere: _matiereController.text.trim(),
      enseignant: _enseignantController.text.trim(),
      horaire: _horaire,
      salle: nouvelleSalle,
      ancienneSalle: ancienne != null && ancienne.salle != nouvelleSalle
          ? ancienne.salle
          : ancienne?.ancienneSalle,
    );
    Navigator.of(context).pop(MapEntry(_jourIndex, seance));
  }

  String? _champObligatoire(String? valeur) {
    if (valeur == null || valeur.trim().isEmpty) {
      return 'Ce champ est obligatoire';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.seanceInitiale == null
              ? 'Ajouter une séance'
              : 'Modifier une séance',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              initialValue: _jourIndex,
              decoration: const InputDecoration(labelText: 'Jour'),
              items: List.generate(
                _jours.length,
                (index) =>
                    DropdownMenuItem(value: index, child: Text(_jours[index])),
              ),
              onChanged: (value) {
                if (value != null) setState(() => _jourIndex = value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Type de séance'),
              items: _types.entries
                  .map(
                    (type) => DropdownMenuItem(
                      value: type.key,
                      child: Text(type.value),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _type = value);
              },
            ),
            const SizedBox(height: 12),
            _champTexte(
              controller: _matiereController,
              label: 'Matière',
              validator: _champObligatoire,
            ),
            const SizedBox(height: 12),
            _champTexte(
              controller: _enseignantController,
              label: 'Enseignant',
              validator: _champObligatoire,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _horaire,
              decoration: const InputDecoration(labelText: 'Horaire'),
              items: _horaires
                  .map(
                    (creneau) =>
                        DropdownMenuItem(value: creneau, child: Text(creneau)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _horaire = value);
              },
            ),
            const SizedBox(height: 12),
            _champTexte(
              controller: _salleController,
              label: 'Salle',
              validator: _champObligatoire,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _enregistrer,
              child: Text(
                widget.seanceInitiale == null
                    ? 'Enregistrer'
                    : 'Enregistrer les modifications',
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
