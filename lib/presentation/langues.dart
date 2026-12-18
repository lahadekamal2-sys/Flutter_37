import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';

/// Délégués de localisation partagés (Material + Cupertino + Widgets).
/// Le pluriel de GlobalMaterialLocalizations déclare aussi Cupertino.
List<LocalizationsDelegate<dynamic>> deleguesLocalisation() => [
  ...GlobalMaterialLocalizations.delegates,
  GlobalWidgetsLocalizations.delegate,
];

/// Enveloppe l'application avec la langue courante et la direction RTL.
/// À brancher sur MaterialApp.builder (production et tests).
Widget envelopperLangue(BuildContext context, Widget? enfant, Langue langue) =>
    LangueCourante(
      langue: langue,
      child: Directionality(
        textDirection: langue.direction,
        child: enfant ?? const SizedBox.shrink(),
      ),
    );

/// Langues de l'interface — fiche §3 : bascule dynamique
/// Français / English / العربية avec passage RTL automatique.
enum Langue {
  francais(Locale('fr')),
  anglais(Locale('en')),
  arabe(Locale('ar'));

  const Langue(this.locale);

  final Locale locale;

  String get code => locale.languageCode;

  String get libelle => switch (this) {
    Langue.francais => 'Français',
    Langue.anglais => 'English',
    Langue.arabe => 'العربية',
  };

  /// L'arabe s'affiche de droite à gauche.
  TextDirection get direction =>
      this == Langue.arabe ? TextDirection.rtl : TextDirection.ltr;

  static Langue depuisCode(String? code) => switch (code) {
    'en' => Langue.anglais,
    'ar' => Langue.arabe,
    _ => Langue.francais,
  };
}

/// Diffuse la langue courante à toute l'interface.
///
/// En l'absence de ce widget (tests unitaires isolés), la langue par défaut
/// reste le français : les clés sont alors affichées telles quelles.
class LangueCourante extends InheritedWidget {
  const LangueCourante({super.key, required this.langue, required super.child});

  final Langue langue;

  static Langue de(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LangueCourante>()?.langue ??
      Langue.francais;

  @override
  bool updateShouldNotify(LangueCourante ancienne) => ancienne.langue != langue;
}

/// Traduit [cle] (chaîne française de référence) dans la langue courante.
///
/// Une clé absente du dictionnaire reste affichée en français : l'application
/// ne casse jamais si une traduction manque.
String t(BuildContext context, String cle) {
  final langue = LangueCourante.de(context);
  if (langue == Langue.francais) return cle;
  return _traductions[langue]?[cle] ?? cle;
}

const _traductions = <Langue, Map<String, String>>{
  Langue.anglais: {
    // Navigation
    "Aujourd'hui": 'Today',
    'Planning': 'Schedule',
    'Alertes': 'Alerts',
    'Profil': 'Profile',
    'Paramètres': 'Settings',
    'FSO Oujda': 'FSO Oujda',
    'Espace étudiant': 'Student space',
    // Accueil
    'Bienvenue': 'Welcome',
    'Voir la semaine': 'See the week',
    'Séances du jour': "Today's sessions",
    'Journée terminée': 'Day finished',
    'Salles libres': 'Free rooms',
    'Pas de cours en ce moment': 'No classes right now',
    'libres sur': 'free out of',
    'min avant': 'min before',
    'Section Aujourd\'hui': "Today's sessions",
    'Prochaine séance': 'Next session',
    'Aucune séance prévue.': 'No session scheduled.',
    'Aucune séance à venir cette semaine': 'No upcoming session this week',
    'Tous': 'All',
    'Cours': 'Lectures',
    'En cours': 'In progress',
    'Reste': 'Left',
    'Dans': 'In',
    'À propos': 'About',
    'j': 'd',
    'Pas de cours le dimanche.': 'No classes on Sunday.',
    'Séance en cours': 'Ongoing session',
    'PROCHAIN COURS': 'NEXT CLASS',
    'ANNULÉE': 'CANCELLED',
    'Annulée': 'Cancelled',
    'Séance annulée': 'Cancelled session',
    'Salle modifiée': 'Room changed',
    'Ancienne salle': 'Old room',
    'Nouvelle salle': 'New room',
    'Ajouter une séance': 'Add a session',
    'Modifier une séance': 'Edit a session',
    'Lundi': 'Monday',
    'Mardi': 'Tuesday',
    'Mercredi': 'Wednesday',
    'Jeudi': 'Thursday',
    'Vendredi': 'Friday',
    'Samedi': 'Saturday',
    'Type de séance': 'Session type',
    'Cours magistral (CM)': 'Lecture (CM)',
    'Travaux dirigés (TD)': 'Tutorial (TD)',
    'Travaux pratiques (TP)': 'Practical session (TP)',
    'Matière': 'Subject',
    'Enregistrer': 'Save',
    'Enregistrer les modifications': 'Save changes',
    'Ce champ est obligatoire': 'This field is required',
    'Salle modifiée :': 'Room changed:',
    'remplacée par': 'replaced by',
    'SALLE MODIFIÉE': 'ROOM CHANGED',
    'Logo de la Faculté des Sciences d’Oujda':
        'Faculty of Sciences of Oujda logo',
    'Mémoriser mon profil': 'Remember my profile',
    'Rouvrir directement mon planning sur cet appareil.':
        'Open my timetable directly on this device.',
    'Brouillon estimé': 'Estimated draft',
    'Les rappels restent désactivés jusqu’à confirmation.':
        'Reminders stay off until confirmed.',
    'Brouillon estimé · rappels désactivés jusqu’à confirmation':
        'Estimated draft · reminders off until confirmed',
    'Brouillon estimé · rappels désactivés': 'Estimated draft · reminders off',
    'Brouillon estimé · modifier pour confirmer':
        'Estimated draft · edit to confirm',
    // Détail
    'Détail de la séance': 'Session details',
    'Rappel actif': 'Reminder on',
    'Activer le rappel': 'Set a reminder',
    'Enseignant': 'Teacher',
    'Salle': 'Room',
    'Horaire': 'Time',
    'Bâtiment & capacité': 'Building & capacity',
    'Plan du campus': 'Campus map',
    // Planning
    'Emploi du temps': 'Timetable',
    'Matière, enseignant ou salle...': 'Subject, teacher or room...',
    'Rechercher une séance': 'Search a session',
    'Exporter': 'Export',
    'Jour': 'Day',
    'Grille': 'Grid',
    'Calendrier': 'Calendar',
    'Semaine': 'Week',
    'Mois': 'Month',
    'Aucune séance ce jour': 'No session on this day',
    'Aucune séance cette semaine': 'No session this week',
    'Résumé de la semaine': 'Week summary',
    'Copier le résumé': 'Copy summary',
    'Copier': 'Copy',
    'Résumé copié': 'Summary copied',
    'Calendrier (.ics)': 'Calendar (.ics)',
    'Exporter la semaine': 'Export the week',
    // Alertes
    'Tout marquer comme lu': 'Mark all as read',
    'Vider l\'historique': 'Clear history',
    'Vider l\'historique des alertes ?': 'Clear the alert history?',
    'Cette action supprime définitivement toutes les alertes.':
        'This permanently deletes every alert.',
    'Vider': 'Clear',
    'Aucune alerte': 'No alerts',
    'Salles': 'Rooms',
    'Annonces': 'Announcements',
    'Voir la séance': 'View the session',
    'Changement de salle': 'Room change',
    'Séance annulée par l\'administration': 'Session cancelled by the office',
    'Séance rétablie': 'Session restored',
    'Annonce officielle': 'Official announcement',
    'Rappel activé': 'Reminder enabled',
    'Rappel désactivé': 'Reminder disabled',
    'Test envoyé': 'Test sent',
    // Profil
    'Modifier': 'Edit',
    'Mes modules du semestre': 'My semester modules',
    'Volume/sem.': 'Hours/week',
    'Séances': 'Sessions',
    'Modules': 'Modules',
    'Les modules apparaîtront dès que le planning sera chargé.':
        'Modules will appear once the timetable is loaded.',
    // Paramètres
    'Préférences': 'Preferences',
    'Langue de l\'interface': 'Interface language',
    'Rappels de cours': 'Class reminders',
    'Apparence & thème': 'Appearance & theme',
    'Clair': 'Light',
    'Sombre': 'Dark',
    'Automatique': 'System',
    'Assistance et informations': 'Help & information',
    'Centre d\'aide (FAQ)': 'Help centre (FAQ)',
    'Confidentialité & données': 'Privacy & data',
    'Contacter le support': 'Contact support',
    'Donner un avis': 'Rate the app',
    'Tester les notifications': 'Test notifications',
    'Rappels désactivés': 'Reminders disabled',
    'Envoyer un e-mail': 'Send an e-mail',
    'Adresse copiée': 'Address copied',
    'Comment fonctionne l\'export .ics ?': 'How does the .ics export work?',
    'Stockage 100% local': '100% local storage',
    'Merci pour votre avis !': 'Thanks for your feedback!',
    'Sélection': 'Selection',
    // Sélection
    'Faculté des Sciences d’Oujda': 'Faculty of Sciences of Oujda',
    'Votre profil': 'Your profile',
    'Partager la grille': 'Share the timetable',
    'Salles libres maintenant': 'Free rooms right now',
    'Filière': 'Programme',
    'Semestre': 'Semester',
    'Groupe': 'Group',
    'CONTINUER': 'CONTINUE',
    // Erreurs
    'Réessayer': 'Retry',
    'Annuler': 'Cancel',
    'Fermer': 'Close',
    'OK': 'OK',
  },
  Langue.arabe: {
    // Navigation
    "Aujourd'hui": 'اليوم',
    'Planning': 'الجدول',
    'Alertes': 'التنبيهات',
    'Profil': 'الملف',
    'Paramètres': 'الإعدادات',
    'FSO Oujda': 'كلية العلوم وجدة',
    'Espace étudiant': 'فضاء الطالب',
    // Accueil
    'Bienvenue': 'مرحبا',
    'Voir la semaine': 'عرض الأسبوع',
    'Séances du jour': 'حصص اليوم',
    'Journée terminée': 'انتهى اليوم',
    'Salles libres': 'القاعات الفارغة',
    'Pas de cours en ce moment': 'لا توجد حصص حاليا',
    'libres sur': 'فارغة من أصل',
    'min avant': 'دقيقة قبل',
    'Section Aujourd\'hui': 'حصص اليوم',
    'Prochaine séance': 'الحصة القادمة',
    'Aucune séance prévue.': 'لا توجد حصة مبرمجة.',
    'Aucune séance à venir cette semaine': 'لا توجد حصص قادمة هذا الأسبوع',
    'Tous': 'الكل',
    'Cours': 'دروس',
    'En cours': 'جارية',
    'Reste': 'يبقى',
    'Dans': 'بعد',
    'À propos': 'حول التطبيق',
    'j': 'ي',
    'Pas de cours le dimanche.': 'لا دروس يوم الأحد.',
    'Séance en cours': 'حصة جارية',
    'PROCHAIN COURS': 'الدرس القادم',
    'ANNULÉE': 'ملغاة',
    'Annulée': 'ملغاة',
    'Séance annulée': 'حصة ملغاة',
    'Salle modifiée': 'تغيير القاعة',
    'Ancienne salle': 'القاعة القديمة',
    'Nouvelle salle': 'القاعة الجديدة',
    'Ajouter une séance': 'إضافة حصة',
    'Modifier une séance': 'تعديل حصة',
    'Lundi': 'الاثنين',
    'Mardi': 'الثلاثاء',
    'Mercredi': 'الأربعاء',
    'Jeudi': 'الخميس',
    'Vendredi': 'الجمعة',
    'Samedi': 'السبت',
    'Type de séance': 'نوع الحصة',
    'Cours magistral (CM)': 'محاضرة (CM)',
    'Travaux dirigés (TD)': 'أعمال موجهة (TD)',
    'Travaux pratiques (TP)': 'أعمال تطبيقية (TP)',
    'Matière': 'المادة',
    'Enregistrer': 'حفظ',
    'Enregistrer les modifications': 'حفظ التعديلات',
    'Ce champ est obligatoire': 'هذا الحقل إجباري',
    'Salle modifiée :': 'تم تغيير القاعة:',
    'remplacée par': 'استبدلت بـ',
    'SALLE MODIFIÉE': 'تم تغيير القاعة',
    'Logo de la Faculté des Sciences d’Oujda': 'شعار كلية العلوم بوجدة',
    'Mémoriser mon profil': 'تذكّر ملفي الشخصي',
    'Rouvrir directement mon planning sur cet appareil.':
        'افتح جدولي مباشرة على هذا الجهاز.',
    'Brouillon estimé': 'مسودة تقديرية',
    'Les rappels restent désactivés jusqu’à confirmation.':
        'تظل التنبيهات معطلة حتى التأكيد.',
    'Brouillon estimé · rappels désactivés jusqu’à confirmation':
        'مسودة تقديرية · التنبيهات معطلة حتى التأكيد',
    'Brouillon estimé · rappels désactivés': 'مسودة تقديرية · التنبيهات معطلة',
    'Brouillon estimé · modifier pour confirmer':
        'مسودة تقديرية · عدّل للتأكيد',
    // Détail
    'Détail de la séance': 'تفاصيل الحصة',
    'Rappel actif': 'التنبيه مفعّل',
    'Activer le rappel': 'تفعيل التنبيه',
    'Enseignant': 'الأستاذ',
    'Salle': 'القاعة',
    'Horaire': 'التوقيت',
    'Bâtiment & capacité': 'المبنى والسعة',
    'Plan du campus': 'خريطة الحرم الجامعي',
    // Planning
    'Emploi du temps': 'جدول الحصص',
    'Matière, enseignant ou salle...': 'المادة أو الأستاذ أو القاعة...',
    'Rechercher une séance': 'البحث عن حصة',
    'Exporter': 'تصدير',
    'Jour': 'يوم',
    'Grille': 'شبكة',
    'Calendrier': 'تقويم',
    'Semaine': 'أسبوع',
    'Mois': 'شهر',
    'Aucune séance ce jour': 'لا توجد حصة في هذا اليوم',
    'Aucune séance cette semaine': 'لا توجد حصة هذا الأسبوع',
    'Résumé de la semaine': 'ملخص الأسبوع',
    'Copier le résumé': 'نسخ الملخص',
    'Copier': 'نسخ',
    'Résumé copié': 'تم النسخ',
    'Calendrier (.ics)': 'تقويم (.ics)',
    'Exporter la semaine': 'تصدير الأسبوع',
    // Alertes
    'Tout marquer comme lu': 'وضع علامة مقروء على الكل',
    'Vider l\'historique': 'إفراغ السجل',
    'Vider l\'historique des alertes ?': 'إفراغ سجل التنبيهات؟',
    'Cette action supprime définitivement toutes les alertes.':
        'سيتم حذف جميع التنبيهات نهائياً.',
    'Vider': 'إفراغ',
    'Aucune alerte': 'لا توجد تنبيهات',
    'Salles': 'القاعات',
    'Annonces': 'الإعلانات',
    'Voir la séance': 'عرض الحصة',
    'Changement de salle': 'تغيير القاعة',
    'Séance annulée par l\'administration': 'حصة ألغتها الإدارة',
    'Séance rétablie': 'الحصة معادة',
    'Annonce officielle': 'إعلان رسمي',
    'Rappel activé': 'تم تفعيل التنبيه',
    'Rappel désactivé': 'تم تعطيل التنبيه',
    'Test envoyé': 'تم إرسال الاختبار',
    // Profil
    'Modifier': 'تعديل',
    'Mes modules du semestre': 'مواد الفصل',
    'Volume/sem.': 'الساعات/أسبوع',
    'Séances': 'الحصص',
    'Modules': 'المواد',
    'Les modules apparaîtront dès que le planning sera chargé.':
        'ستظهر المواد بعد تحميل الجدول.',
    // Paramètres
    'Préférences': 'التفضيلات',
    'Langue de l\'interface': 'لغة الواجهة',
    'Rappels de cours': 'تنبيهات الحصص',
    'Apparence & thème': 'المظهر والثيم',
    'Clair': 'فاتح',
    'Sombre': 'داكن',
    'Automatique': 'النظام',
    'Assistance et informations': 'المساعدة والمعلومات',
    'Centre d\'aide (FAQ)': 'مركز المساعدة',
    'Confidentialité & données': 'الخصوصية والبيانات',
    'Contacter le support': 'التواصل مع الدعم',
    'Donner un avis': 'قيّم التطبيق',
    'Tester les notifications': 'اختبار الإشعارات',
    'Rappels désactivés': 'التنبيهات معطلة',
    'Envoyer un e-mail': 'إرسال بريد',
    'Adresse copiée': 'تم نسخ العنوان',
    'Comment fonctionne l\'export .ics ?': 'كيف يعمل تصدير .ics؟',
    'Stockage 100% local': 'تخزين محلي 100%',
    'Merci pour votre avis !': 'شكراً على تقييمكم!',
    'Sélection': 'الاختيار',
    // Sélection
    'Faculté des Sciences d’Oujda': 'كلية العلوم بوجدة',
    'Votre profil': 'ملفك الشخصي',
    'Partager la grille': 'مشاركة الجدول',
    'Salles libres maintenant': 'القاعات الفارغة الآن',
    'Filière': 'التخصص',
    'Semestre': 'الفصل',
    'Groupe': 'المجموعة',
    'CONTINUER': 'متابعة',
    // Erreurs
    'Réessayer': 'إعادة المحاولة',
    'Annuler': 'إلغاء',
    'Fermer': 'إغلاق',
    'OK': 'موافق',
  },
};
