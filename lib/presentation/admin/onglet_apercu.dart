part of '../admin_screen.dart';

/// Onglet Aperçu : 4 cartes KPI monochromes (Séances, Filières, Locaux,
/// Groupes), carte Filières (Nom · X séances), activité récente (6 dernières
/// entrées du journal).
class _OngletApercu extends StatefulWidget {
  const _OngletApercu();

  @override
  State<_OngletApercu> createState() => _OngletApercuState();
}

class _OngletApercuState extends State<_OngletApercu>
    with AutomaticKeepAliveClientMixin<_OngletApercu> {
  late Future<_VueApercu> _chargement;
  TabController? _tabController;
  int? _dernierOnglet;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _chargement = _charger(context.read<GestionAcademique>());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = DefaultTabController.of(context);
    if (identical(controller, _tabController)) return;
    _tabController?.removeListener(_onTabChanged);
    _tabController = controller;
    _dernierOnglet = controller.index;
    controller.addListener(_onTabChanged);
  }

  @override
  void dispose() {
    _tabController?.removeListener(_onTabChanged);
    super.dispose();
  }

  void _onTabChanged() {
    final index = _tabController?.index;
    if (index == null) return;
    if (index == 0 && _dernierOnglet != 0) {
      setState(() {
        _chargement = _charger(context.read<GestionAcademique>());
      });
    }
    _dernierOnglet = index;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return FutureBuilder<_VueApercu>(
      future: _chargement,
      builder: (context, instantane) {
        if (!instantane.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final vue = instantane.data!;
        final couleurs = Theme.of(context).colorScheme;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                for (final kpi in [
                  (t(context, 'Séances'), vue.totalSeances),
                  (t(context, 'Filières'), vue.catalogue.length),
                  (t(context, 'Locaux'), vue.locaux.length),
                  (
                    t(context, 'Groupes'),
                    vue.catalogue.values.fold(
                      0,
                      (total, semestres) =>
                          total +
                          semestres.values.fold(
                            0,
                            (somme, groupes) => somme + groupes.length,
                          ),
                    ),
                  ),
                ]) ...[
                  Expanded(child: _kpi(context, kpi.$1, kpi.$2)),
                  const SizedBox(width: 10),
                ],
              ],
            ),
            const SizedBox(height: 16),
            _carteAdmin(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _titreCarteAdmin(context, t(context, 'Filières')),
                  const SizedBox(height: 8),
                  if (vue.catalogue.isEmpty)
                    Text(
                      '—',
                      style: TextStyle(color: couleurs.onSurfaceVariant),
                    )
                  else
                    for (final filiere in vue.catalogue.entries) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          '${filiere.key} · '
                          '${vue.seancesParFiliere[filiere.key] ?? 0} '
                          '${t(context, 'Séances')}',
                          style: TextStyle(
                            fontSize: 13,
                            color: _encreAdmin(context),
                          ),
                        ),
                      ),
                    ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _carteAdmin(
              context,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _titreCarteAdmin(context, t(context, 'Alertes')),
                  const SizedBox(height: 8),
                  Text(
                    t(context, 'Activité récente'),
                    style: TextStyle(
                      fontSize: 12,
                      color: couleurs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  if (vue.journal.isEmpty)
                    Text(
                      '—',
                      style: TextStyle(color: couleurs.onSurfaceVariant),
                    )
                  else
                    for (final entree in vue.journal.take(6)) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Text(
                          '${entree.action} · ${entree.cible}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: _encreAdmin(context),
                          ),
                        ),
                      ),
                    ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<_VueApercu> _charger(GestionAcademique gestion) async {
    final catalogueFuture = gestion.lireCatalogue();
    final locauxFuture = gestion.listerLocaux();
    final journalFuture = gestion.chargerJournal();
    final selectionsFuture = gestion.listerPlannings();
    final catalogue = await catalogueFuture;
    final locaux = await locauxFuture;
    final journal = await journalFuture;
    final selections = await selectionsFuture;
    final plannings = await Future.wait(selections.map(gestion.lirePlanning));
    final seancesParFiliere = <String, int>{};
    var totalSeances = 0;
    for (var index = 0; index < selections.length; index++) {
      final selection = selections[index];
      final planning = plannings[index];
      final total = planning.values.fold<int>(
        0,
        (total, seances) => total + seances.length,
      );
      totalSeances += total;
      seancesParFiliere[selection.filiere] =
          (seancesParFiliere[selection.filiere] ?? 0) + total;
    }
    return (
      catalogue: catalogue,
      locaux: locaux,
      journal: journal,
      totalSeances: totalSeances,
      seancesParFiliere: seancesParFiliere,
    );
  }
}

typedef _VueApercu = ({
  PlanningCatalogue catalogue,
  List<LocalSalle> locaux,
  List<EntreeJournal> journal,
  int totalSeances,
  Map<String, int> seancesParFiliere,
});

Widget _kpi(BuildContext context, String label, int valeur) {
  final couleurs = Theme.of(context).colorScheme;
  return Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: BoxDecoration(
      color: couleurs.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: couleurs.outlineVariant),
    ),
    child: Column(
      children: [
        Text(
          '$valeur',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: _encreAdmin(context),
            fontFeatures: FsoTypographie.chiffresTabulaires,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: 10.5, color: couleurs.onSurfaceVariant),
        ),
      ],
    ),
  );
}
