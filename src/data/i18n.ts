import {
  AdminAuditEntry,
  AppLanguage,
  FiliereInfo,
  FsoAlert,
  FsoRoom,
  FsoSession,
  FsoSessionType,
} from '../types/fso';

export const DAYS_I18N: Record<AppLanguage, string[]> = {
  fr: ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi'],
  ar: ['الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'],
  en: ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'],
};

export const DAYS_SHORT_I18N: Record<AppLanguage, string[]> = {
  fr: ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven', 'Sam'],
  ar: ['إثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'],
  en: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
};

export function tr(lang: AppLanguage, fr: string, en: string, ar: string): string {
  if (lang === 'ar') return ar;
  if (lang === 'en') return en;
  return fr;
}

export const UI_TEXT = {
  fr: {
    appName: 'FSO Oujda',
    facultySubtitle: 'Université Mohammed Ier',
    navToday: 'Aujourd’hui',
    navWeek: 'Planning',
    navSearch: 'Rechercher',
    navAlerts: 'Alertes',
    navProfile: 'Profil',
    navSettings: 'Paramètres',
    offlineBannerPrefix: 'Hors ligne · données du',
    onlineLabel: 'En ligne',
    offlineLabel: 'Hors ligne',
    onboardingTitle: 'Bienvenue à la Faculté des Sciences d’Oujda',
    onboardingSubtitle:
      'Sélectionnez votre profil étudiant pour accéder à votre emploi du temps officiel.',
    stepFiliere: 'Filière',
    stepSemestre: 'Semestre',
    stepGroupe: 'Groupe',
    onboardingCta: 'Entrer dans mon espace',
    nextCourseLabel: 'Prochaine séance',
    currentCourseLabel: 'En cours',
    noMoreCoursesToday: 'Journée terminée',
    sundayPreviewLabel: 'Programme de lundi',
    startsIn: 'Dans',
    endsIn: 'Reste',
    todaySessionsTitle: 'Aujourd’hui',
    todayWelcomeMorning: 'Bonjour',
    todayWelcomeEvening: 'Bonjour',
    todayWelcomeSubtitle: '',
    noSessionsDay: 'Aucune séance prévue.',
    viewDay: 'Jour',
    viewGrid: 'Grille',
    viewMonth: 'Mois',
    todayJumpLabel: 'Aujourd’hui',
    sessionsCountLabel: 'séances',
    remindMe: 'Rappel automatique',
    remindDesc: 'Notification locale',
    remindBeforeSuffix: 'min avant · actif sur 4 semaines',
    roomChangedTag: 'Salle modifiée',
    cancelledTag: 'Annulée',
    previousRoom: 'Ancienne salle',
    searchPlaceholder: 'Module, enseignant ou salle…',
    searchEmpty: 'Aucune séance trouvée.',
    alertsTitle: 'Alertes & annonces',
    alertsSubtitle: 'Changements de salles, annulations et avis de la scolarité.',
    markAllRead: 'Tout marquer lu',
    noAlerts: 'Aucune alerte récente.',
    openSessionAction: 'Voir la séance',
    profileTitle: 'Mon profil universitaire',
    profileSubtitle: 'Informations académiques sélectionnées',
    profileWeeklyHours: 'Heures / semaine',
    profileModulesTitle: 'Mes modules du semestre',
    profileDepartmentLabel: 'Département',
    profileRemindersActive: 'Rappels actifs',
    settingsTitle: 'Paramètres',
    reminderTiming: 'Délai de rappel',
    themeLabel: 'Apparence',
    themeLight: 'Clair',
    themeDark: 'Sombre',
    themeAuto: 'Auto',
    languageLabel: 'Langue',
    academicSelection: 'Parcours académique',
    changeSelection: 'Modifier mon parcours',
    syncSection: 'Synchronisation',
    syncNow: 'Actualiser',
    lastSyncLabel: 'Actualisé le',
    pendingServerChanges: 'mises à jour disponibles',
    adminAccessBtn: 'Administration',
    adminTitle: 'Administration · FSO Oujda',
    adminCodeHint: 'Portail réservé à la scolarité',
    adminCodePlaceholder: 'Code d’accès',
    adminUnlock: 'Connexion',
    adminConflictError: 'Conflit : cette salle est déjà occupée sur ce créneau.',
    adminTeacherConflictError: 'Conflit : cet enseignant intervient déjà sur ce créneau.',
    adminGroupConflictError: 'Conflit : ce groupe a déjà une séance sur ce créneau.',
    adminSavedOk: 'Modification enregistrée.',
    filterAll: 'Tous',
    studentProfileTag: 'Profil étudiant',
    placesLabel: 'places',
    mapLabel: 'Plan du campus',
    closeLabel: 'Fermer',
    teacherSearchHint: 'Voir ses séances',
    typeCours: 'Cours',
    typeTD: 'TD',
    typeTP: 'TP',
  },
  ar: {
    appName: 'كلية العلوم وجدة',
    facultySubtitle: 'جامعة محمد الأول · وجدة',
    navToday: 'اليوم',
    navWeek: 'الجدول',
    navSearch: 'بحث',
    navAlerts: 'التنبيهات',
    navProfile: 'ملفي',
    navSettings: 'الإعدادات',
    offlineBannerPrefix: 'بدون اتصال · بيانات',
    onlineLabel: 'متصل',
    offlineLabel: 'بدون اتصال',
    onboardingTitle: 'مرحباً بكم في كلية العلوم وجدة',
    onboardingSubtitle: 'اختر ملفك الدراسي للدخول إلى جدول حصصك الرسمي.',
    stepFiliere: 'المسلك',
    stepSemestre: 'الفصل',
    stepGroupe: 'الفوج',
    onboardingCta: 'الدخول إلى جدولي',
    nextCourseLabel: 'الحصة القادمة',
    currentCourseLabel: 'جارية الآن',
    noMoreCoursesToday: 'انتهت حصص اليوم',
    sundayPreviewLabel: 'برنامج يوم الإثنين',
    startsIn: 'بعد',
    endsIn: 'المتبقي',
    todaySessionsTitle: 'اليوم',
    todayWelcomeMorning: 'مرحباً',
    todayWelcomeEvening: 'مرحباً',
    todayWelcomeSubtitle: '',
    noSessionsDay: 'لا توجد حصص مبرمجة.',
    viewDay: 'اليوم',
    viewGrid: 'الشبكة',
    viewMonth: 'الشهر',
    todayJumpLabel: 'اليوم',
    sessionsCountLabel: 'حصص',
    remindMe: 'تذكير تلقائي',
    remindDesc: 'إشعار محلي',
    remindBeforeSuffix: 'دقيقة قبل الحصة · مبرمج لـ 4 أسابيع',
    roomChangedTag: 'تغيير القاعة',
    cancelledTag: 'ملغاة',
    previousRoom: 'القاعة السابقة',
    searchPlaceholder: 'وحدة، أستاذ أو قاعة…',
    searchEmpty: 'لم يتم العثور على حصص.',
    alertsTitle: 'التنبيهات والإعلانات',
    alertsSubtitle: 'تغييرات القاعات، الحصص الملغاة وإعلانات الإدارة.',
    markAllRead: 'تحديد الكل كمقروء',
    noAlerts: 'لا توجد تنبيهات حالياً.',
    openSessionAction: 'عرض الحصة',
    profileTitle: 'ملفي الجامعي',
    profileSubtitle: 'المعلومات الدراسية المختارة',
    profileWeeklyHours: 'الساعات الأسبوعية',
    profileModulesTitle: 'وحدات الفصل الدراسي',
    profileDepartmentLabel: 'الشعبة',
    profileRemindersActive: 'تذكيرات مفعلة',
    settingsTitle: 'الإعدادات',
    reminderTiming: 'توقيت التذكير',
    themeLabel: 'المظهر',
    themeLight: 'فاتح',
    themeDark: 'داكن',
    themeAuto: 'تلقائي',
    languageLabel: 'اللغة',
    academicSelection: 'المسار الدراسي',
    changeSelection: 'تغيير المسلك أو الفوج',
    syncSection: 'المزامنة',
    syncNow: 'تحديث',
    lastSyncLabel: 'آخر تحديث',
    pendingServerChanges: 'تحديثات متوفرة',
    adminAccessBtn: 'الإدارة',
    adminTitle: 'إدارة الكلية · وجدة',
    adminCodeHint: 'بوابة مخصصة لمصلحة الشؤون الطلابية',
    adminCodePlaceholder: 'رمز الولوج للإدارة',
    adminUnlock: 'دخول',
    adminConflictError: 'تعارض: هذه القاعة محجوزة في نفس التوقيت.',
    adminTeacherConflictError: 'تعارض: الأستاذ مبرمج في حصة أخرى في نفس التوقيت.',
    adminGroupConflictError: 'تعارض: الفوج لديه حصة أخرى في نفس التوقيت.',
    adminSavedOk: 'تم حفظ التعديل بنجاح.',
    filterAll: 'الكل',
    studentProfileTag: 'حساب الطالب',
    placesLabel: 'مقعد',
    mapLabel: 'خريطة الكلية',
    closeLabel: 'إغلاق',
    teacherSearchHint: 'حصص الأستاذ',
    typeCours: 'محاضرة',
    typeTD: 'أشغال موجهة',
    typeTP: 'أشغال تطبيقية',
  },
  en: {
    appName: 'FSO Oujda',
    facultySubtitle: 'Mohammed First University',
    navToday: 'Today',
    navWeek: 'Schedule',
    navSearch: 'Search',
    navAlerts: 'Alerts',
    navProfile: 'Profile',
    navSettings: 'Settings',
    offlineBannerPrefix: 'Offline · cached from',
    onlineLabel: 'Online',
    offlineLabel: 'Offline',
    onboardingTitle: 'Welcome to the Faculty of Sciences of Oujda',
    onboardingSubtitle:
      'Select your student track to open your official university timetable.',
    stepFiliere: 'Program',
    stepSemestre: 'Semester',
    stepGroupe: 'Group',
    onboardingCta: 'Enter my space',
    nextCourseLabel: 'Next session',
    currentCourseLabel: 'In progress',
    noMoreCoursesToday: 'Day complete',
    sundayPreviewLabel: 'Monday preview',
    startsIn: 'In',
    endsIn: 'Ends in',
    todaySessionsTitle: 'Today',
    todayWelcomeMorning: 'Hello',
    todayWelcomeEvening: 'Hello',
    todayWelcomeSubtitle: '',
    noSessionsDay: 'No sessions scheduled.',
    viewDay: 'Day',
    viewGrid: 'Grid',
    viewMonth: 'Month',
    todayJumpLabel: 'Today',
    sessionsCountLabel: 'sessions',
    remindMe: 'Automatic reminder',
    remindDesc: 'Local notification',
    remindBeforeSuffix: 'min before · active for 4 weeks',
    roomChangedTag: 'Room changed',
    cancelledTag: 'Cancelled',
    previousRoom: 'Previous room',
    searchPlaceholder: 'Module, instructor or room…',
    searchEmpty: 'No sessions found.',
    alertsTitle: 'Alerts & Notices',
    alertsSubtitle: 'Room changes, cancellations and administration updates.',
    markAllRead: 'Mark all read',
    noAlerts: 'No recent alerts.',
    openSessionAction: 'View session',
    profileTitle: 'My academic profile',
    profileSubtitle: 'Selected academic details',
    profileWeeklyHours: 'Hours / week',
    profileModulesTitle: 'Semester modules',
    profileDepartmentLabel: 'Department',
    profileRemindersActive: 'Active reminders',
    settingsTitle: 'Settings',
    reminderTiming: 'Reminder lead time',
    themeLabel: 'Appearance',
    themeLight: 'Light',
    themeDark: 'Dark',
    themeAuto: 'Auto',
    languageLabel: 'Language',
    academicSelection: 'Academic track',
    changeSelection: 'Change my track',
    syncSection: 'Sync',
    syncNow: 'Refresh',
    lastSyncLabel: 'Updated on',
    pendingServerChanges: 'updates available',
    adminAccessBtn: 'Administration',
    adminTitle: 'Administration · FSO Oujda',
    adminCodeHint: 'Restricted academic office portal',
    adminCodePlaceholder: 'Access code',
    adminUnlock: 'Sign in',
    adminConflictError: 'Conflict: this room is already booked at this time.',
    adminTeacherConflictError: 'Conflict: this instructor already has a session at this time.',
    adminGroupConflictError: 'Conflict: this group already has a session at this time.',
    adminSavedOk: 'Changes saved.',
    filterAll: 'All',
    studentProfileTag: 'Student profile',
    placesLabel: 'seats',
    mapLabel: 'Campus map',
    closeLabel: 'Close',
    teacherSearchHint: 'View classes',
    typeCours: 'Lecture',
    typeTD: 'TD',
    typeTP: 'TP',
  },
} as const;

export function getRoomLabel(room: FsoRoom | undefined, lang: AppLanguage): string {
  if (!room) return '';
  if (lang === 'ar') return room.nameAr;
  if (lang === 'en') return room.nameEn || room.name;
  return room.name;
}

export function getRoomBuildingLabel(room: FsoRoom | undefined, lang: AppLanguage): string {
  if (!room) return '';
  if (lang === 'ar') return room.buildingAr;
  if (lang === 'en') return room.buildingEn || room.building;
  return room.building;
}

export function getModuleLabel(
  sess: Pick<FsoSession, 'moduleFr' | 'moduleEn' | 'moduleAr'>,
  lang: AppLanguage,
): string {
  if (lang === 'ar') return sess.moduleAr;
  if (lang === 'en') return sess.moduleEn || sess.moduleFr;
  return sess.moduleFr;
}

export function getFiliereLabel(info: FiliereInfo, lang: AppLanguage): string {
  if (lang === 'ar') return info.nameAr;
  if (lang === 'en') return info.nameEn || info.nameFr;
  return info.nameFr;
}

export function getFiliereDeptLabel(info: FiliereInfo, lang: AppLanguage): string {
  if (lang === 'ar') return info.departmentAr;
  if (lang === 'en') return info.departmentEn || info.departmentFr;
  return info.departmentFr;
}

export function getAlertTitle(al: FsoAlert, lang: AppLanguage): string {
  if (lang === 'ar') return al.titleAr;
  if (lang === 'en') return al.titleEn || al.titleFr;
  return al.titleFr;
}

export function getAlertDetail(al: FsoAlert, lang: AppLanguage): string {
  if (lang === 'ar') return al.detailAr;
  if (lang === 'en') return al.detailEn || al.detailFr;
  return al.detailFr;
}

export function getAuditAction(entry: AdminAuditEntry, lang: AppLanguage): string {
  if (lang === 'ar') return entry.actionAr;
  if (lang === 'en') return entry.actionEn || entry.actionFr;
  return entry.actionFr;
}

export function getSessionTypeLabel(
  type: FsoSessionType,
  t: (typeof UI_TEXT)[AppLanguage],
): string {
  if (type === 'Cours') return t.typeCours;
  if (type === 'TD') return t.typeTD;
  return t.typeTP;
}
