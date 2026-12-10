import React, { useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import {
  Bell,
  CheckCircle2,
  ChevronDown,
  Copy,
  HelpCircle,
  Info,
  Mail,
  MessageSquareHeart,
  Palette,
  RefreshCw,
  Send,
  Star,
} from 'lucide-react';
import { useFso } from '../context/FsoContext';
import { tr } from '../data/i18n';
import { ReminderMinutes, ThemePreference } from '../types/fso';

type OpenSettingsSection =
  | 'reminder'
  | 'appearance'
  | 'sync'
  | 'faq'
  | 'feedback'
  | 'contact'
  | 'about'
  | null;

const FSO_FAQ_ITEMS = [
  {
    id: 'faq_profile',
    qFr: 'Comment changer ma filière, mon semestre ou mon groupe ?',
    qEn: 'How do I change my program, semester, or group?',
    qAr: 'كيف أغيّر المسلك أو الفصل أو الفوج؟',
    aFr: 'Ouvrez l’onglet Profil puis appuyez sur « Modifier » pour sélectionner un autre parcours universitaire à tout moment.',
    aEn: 'Open the Profile tab and tap "Edit" to switch to another program, semester, or group anytime.',
    aAr: 'افتح تبويب ملفي ثم اضغط على « تعديل » لاختيار مسلك أو فصل أو فوج جديد في أي وقت.',
  },
  {
    id: 'faq_offline',
    qFr: 'L’application fonctionne-t-elle sans connexion Internet ?',
    qEn: 'Does the app work offline without an internet connection?',
    qAr: 'هل يعمل التطبيق بدون اتصال بالإنترنت؟',
    aFr: 'Oui. Une fois votre parcours chargé, vos séances et salles restent accessibles hors ligne dans les amphithéâtres.',
    aEn: 'Yes. Once your schedule is loaded, all your sessions and rooms remain available offline inside lecture halls.',
    aAr: 'نعم، بعد تحميل جدولك، تبقى جميع الحصص والقاعات متاحة للتصفح حتى بدون شبكة داخل المدرجات.',
  },
  {
    id: 'faq_reminders',
    qFr: 'Comment activer les rappels avant mes séances ?',
    qEn: 'How do I enable reminders before my classes?',
    qAr: 'كيف أفعّل التذكير التلقائي قبل الحصص؟',
    aFr: 'Appuyez sur une séance pour ouvrir sa fiche et activez « Rappel automatique ». Vous pouvez choisir le délai (5, 15 ou 30 min) dans Rappels de cours.',
    aEn: 'Tap any session to open its details and toggle "Automatic reminder". You can set the lead time (5, 15, or 30 min) under Class reminders.',
    aAr: 'اضغط على أي حصة لفتح بطاقتها ثم فعّل « تذكير تلقائي ». يمكنك ضبط التوقيت (5 أو 15 أو 30 دقيقة) من إعداد تذكير الحصص.',
  },
  {
    id: 'faq_export',
    qFr: 'Comment exporter mon emploi du temps sur mon téléphone ?',
    qEn: 'How can I export my timetable to my phone?',
    qAr: 'كيف أصدّر جدول الحصص إلى هاتفي أو بصيغة PDF؟',
    aFr: 'Dans l’onglet Planning, utilisez le bouton « .ics » pour l’ajouter à votre calendrier ou « PDF » pour l’imprimer.',
    aEn: 'In the Schedule tab, tap ".ics" to add it to your phone calendar or "PDF" to print or save a copy.',
    aAr: 'في تبويب الجدول، استعمل زر « .ics » لإضافة الحصص إلى تقويم الهاتف أو « PDF » للطباعة.',
  },
  {
    id: 'faq_changes',
    qFr: 'Où voir les changements de salle ou cours annulés ?',
    qEn: 'Where can I see room changes or cancelled classes?',
    qAr: 'أين تظهر تغييرات القاعات أو الحصص الملغاة؟',
    aFr: 'Toutes les annonces de la scolarité figurent dans l’onglet Alertes et sont signalées directement sur les séances concernées.',
    aEn: 'All administration notices appear in the Alerts tab and are highlighted directly on the affected sessions.',
    aAr: 'تظهر جميع مستجدات الإدارة في تبويب التنبيهات ويتم تمييزها مباشرة داخل الحصص المعنية.',
  },
];

export const SettingsView: React.FC = () => {
  const {
    prefs,
    t,
    lastSyncAt,
    pendingServerDiffs,
    isSyncing,
    updatePrefs,
    syncNow,
    showToast,
  } = useFso();

  // All settings & support sections start collapsed until explicitly clicked
  const [openSection, setOpenSection] = useState<OpenSettingsSection>(null);
  const [openFaqId, setOpenFaqId] = useState<string | null>(null);

  // Feedback state
  const [rating, setRating] = useState<number>(5);
  const [feedbackTopic, setFeedbackTopic] = useState<'design' | 'schedule' | 'idea' | 'bug'>('design');
  const [feedbackText, setFeedbackText] = useState('');
  const [feedbackSent, setFeedbackSent] = useState(false);

  // Creator contact quick message state
  const [contactSubject, setContactSubject] = useState('');
  const [contactMessage, setContactMessage] = useState('');

  const lang = prefs.language;

  const toggleSection = (sec: Exclude<OpenSettingsSection, null>) => {
    setOpenSection((prev) => (prev === sec ? null : sec));
  };

  const currentThemeSummary =
    prefs.theme === 'light'
      ? t.themeLight
      : prefs.theme === 'dark'
      ? t.themeDark
      : tr(lang, 'Système (Auto)', 'System (Auto)', 'تلقائي (النظام)');

  const handleCopy = async (value: string, labelFr: string, labelEn: string, labelAr: string) => {
    try {
      await navigator.clipboard.writeText(value);
      showToast(
        tr(lang, `${labelFr} copié`, `${labelEn} copied`, `تم نسخ ${labelAr}`),
        'info',
      );
    } catch {
      showToast(value, 'info');
    }
  };

  const handleSubmitFeedback = (e: React.FormEvent) => {
    e.preventDefault();
    if (!feedbackText.trim() && rating === 0) return;
    try {
      const prev = JSON.parse(localStorage.getItem('fso_app_feedback_v1') || '[]');
      prev.unshift({
        rating,
        topic: feedbackTopic,
        message: feedbackText.trim(),
        createdAt: new Date().toISOString(),
      });
      localStorage.setItem('fso_app_feedback_v1', JSON.stringify(prev.slice(0, 20)));
    } catch {
      // ignore storage quota errors
    }
    setFeedbackText('');
    setFeedbackSent(true);
    showToast(
      tr(
        lang,
        'Merci ! Votre avis a bien été enregistré.',
        'Thank you! Your feedback has been saved.',
        'شكراً لك! تم تسجيل رأيك بنجاح.',
      ),
      'success',
    );
  };

  const handleSendContact = (e: React.FormEvent) => {
    e.preventDefault();
    const message = contactMessage.trim();
    if (!message) return;
    const subject =
      contactSubject.trim() ||
      tr(lang, 'Message · Application FSO Oujda', 'Message · FSO Oujda App', 'رسالة · تطبيق كلية العلوم وجدة');
    const body = `${message}\n\n[${prefs.filiere} · ${prefs.semestre} · ${prefs.groupe}]`;
    const mailtoUrl = `mailto:contact@ump-fso.app?subject=${encodeURIComponent(
      subject,
    )}&body=${encodeURIComponent(body)}`;
    const link = document.createElement('a');
    link.href = mailtoUrl;
    document.body.appendChild(link);
    link.click();
    document.body.removeChild(link);

    setContactSubject('');
    setContactMessage('');
    showToast(
      tr(
        lang,
        'Ouverture de votre messagerie avec le message pré-rempli.',
        'Opening your mail client with your pre-filled message.',
        'جاري فتح تطبيق البريد برسالتك الجاهزة.',
      ),
      'info',
    );
  };

  return (
    <div className="space-y-5 max-w-2xl mx-auto">
      {/* Unboxed Editorial Page Header */}
      <div>
        <h1 className="font-display font-bold text-[26px] tracking-tight text-[#0F172A] dark:text-white leading-tight">
          {t.settingsTitle}
        </h1>
        <p className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-1 font-medium">
          {tr(
            lang,
            'Préférences, synchronisation et assistance',
            'Preferences, sync, and support',
            'التفضيلات، المزامنة والدعم الفني',
          )}
        </p>
      </div>

      {/* Group 1: Preferences (Click-to-Expand) */}
      <div className="space-y-2">
        <h2 className="text-[11px] font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8] px-1">
          {tr(lang, 'Préférences', 'Preferences', 'التفضيلات')}
        </h2>

        <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
          {/* 1. Rappels de cours */}
          <div>
            <button
              type="button"
              aria-expanded={openSection === 'reminder'}
              onClick={() => toggleSection('reminder')}
              className="w-full px-4 py-3.5 flex items-center justify-between gap-3 text-start min-h-[56px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.02] transition-colors"
            >
              <div className="flex items-center gap-3 min-w-0">
                <Bell className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0" />
                <div className="min-w-0">
                  <div className="font-medium text-sm text-[#0F172A] dark:text-white">
                    {tr(lang, 'Rappels de cours', 'Class reminders', 'تذكير الحصص')}
                  </div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8] font-mono tabular-nums">
                    {tr(
                      lang,
                      `${prefs.reminderMinutes} min avant le début`,
                      `${prefs.reminderMinutes} min before start`,
                      `قبل بـ ${prefs.reminderMinutes} دقيقة`,
                    )}
                  </div>
                </div>
              </div>
              <ChevronDown
                className={`w-4 h-4 text-[#94A3B8] shrink-0 transition-transform ${
                  openSection === 'reminder' ? 'rotate-180' : ''
                }`}
              />
            </button>

            <AnimatePresence initial={false}>
              {openSection === 'reminder' && (
                <motion.div
                  initial={{ opacity: 0, y: -4 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -4 }}
                  transition={{ duration: 0.14 }}
                  className="bg-[#F8FAFC] dark:bg-white/[0.02] border-t border-black/[0.05] dark:border-white/[0.06] px-4 py-3.5 space-y-2.5"
                >
                  <p className="text-xs text-[#475569] dark:text-[#94A3B8]">
                    {tr(
                      lang,
                      'Choisissez combien de temps avant une séance recevoir votre notification.',
                      'Choose how early before a session to trigger your reminder.',
                      'اختر المدة الزمنية للتذكير قبل بداية كل حصة مفعلة.',
                    )}
                  </p>
                  <div className="grid grid-cols-3 p-0.5 rounded-[10px] bg-[#E8ECF2] dark:bg-[#161B26] border border-black/[0.04] dark:border-white/[0.05]">
                    {([5, 15, 30] as ReminderMinutes[]).map((mins) => {
                      const active = prefs.reminderMinutes === mins;
                      return (
                        <button
                          key={mins}
                          type="button"
                          onClick={() => updatePrefs({ reminderMinutes: mins })}
                          className={`min-h-[34px] px-3 rounded-[8px] font-mono tabular-nums text-xs transition-colors ${
                            active
                              ? 'bg-white dark:bg-[#252C3B] text-[#0F172A] dark:text-white font-semibold shadow-2xs'
                              : 'text-[#64748B] dark:text-[#94A3B8] font-medium'
                          }`}
                        >
                          {mins} min
                        </button>
                      );
                    })}
                  </div>
                </motion.div>
              )}
            </AnimatePresence>
          </div>

          {/* 2. Apparence & thème */}
          <div>
            <button
              type="button"
              aria-expanded={openSection === 'appearance'}
              onClick={() => toggleSection('appearance')}
              className="w-full px-4 py-3.5 flex items-center justify-between gap-3 text-start min-h-[56px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.02] transition-colors"
            >
              <div className="flex items-center gap-3 min-w-0">
                <Palette className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0" />
                <div className="min-w-0">
                  <div className="font-medium text-sm text-[#0F172A] dark:text-white">
                    {tr(lang, 'Apparence & thème', 'Display & theme', 'المظهر والسمة')}
                  </div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                    {currentThemeSummary}
                  </div>
                </div>
              </div>
              <ChevronDown
                className={`w-4 h-4 text-[#94A3B8] shrink-0 transition-transform ${
                  openSection === 'appearance' ? 'rotate-180' : ''
                }`}
              />
            </button>

            <AnimatePresence initial={false}>
              {openSection === 'appearance' && (
                <motion.div
                  initial={{ opacity: 0, y: -4 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -4 }}
                  transition={{ duration: 0.14 }}
                  className="bg-[#F8FAFC] dark:bg-white/[0.02] border-t border-black/[0.05] dark:border-white/[0.06] px-4 py-3.5 space-y-2.5"
                >
                  <p className="text-xs text-[#475569] dark:text-[#94A3B8]">
                    {tr(
                      lang,
                      'Adaptez le mode d’affichage ou laissez l’application suivre les réglages de votre appareil.',
                      'Pick light or dark appearance, or follow your device system theme automatically.',
                      'اختر الوضع الفاتح أو الداكن، أو اتركه يتبع إعدادات جهازك تلقائياً.',
                    )}
                  </p>
                  <div className="grid grid-cols-3 p-0.5 rounded-[10px] bg-[#E8ECF2] dark:bg-[#161B26] border border-black/[0.04] dark:border-white/[0.05]">
                    {(
                      [
                        { id: 'light', label: t.themeLight },
                        { id: 'dark', label: t.themeDark },
                        { id: 'auto', label: t.themeAuto },
                      ] as { id: ThemePreference; label: string }[]
                    ).map((opt) => {
                      const active = prefs.theme === opt.id;
                      return (
                        <button
                          key={opt.id}
                          type="button"
                          onClick={() => updatePrefs({ theme: opt.id })}
                          className={`min-h-[34px] px-3 rounded-[8px] text-xs transition-colors ${
                            active
                              ? 'bg-white dark:bg-[#252C3B] text-[#0F172A] dark:text-white font-semibold shadow-2xs'
                              : 'text-[#64748B] dark:text-[#94A3B8] font-medium'
                          }`}
                        >
                          {opt.label}
                        </button>
                      );
                    })}
                  </div>
                </motion.div>
              )}
            </AnimatePresence>
          </div>

          {/* 3. État de synchronisation */}
          <div>
            <button
              type="button"
              aria-expanded={openSection === 'sync'}
              onClick={() => toggleSection('sync')}
              className="w-full px-4 py-3.5 flex items-center justify-between gap-3 text-start min-h-[56px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.02] transition-colors"
            >
              <div className="flex items-center gap-3 min-w-0">
                <RefreshCw
                  className={`w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0 ${
                    isSyncing ? 'animate-spin text-[#1A73E8] dark:text-[#60A5FA]' : ''
                  }`}
                />
                <div className="min-w-0">
                  <div className="font-medium text-sm text-[#0F172A] dark:text-white">
                    {tr(lang, 'Synchronisation des horaires', 'Schedule sync', 'مزامنة الجداول')}
                  </div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8] font-mono tabular-nums truncate">
                    {lastSyncAt}
                    {pendingServerDiffs > 0 ? ` · +${pendingServerDiffs}` : ''}
                  </div>
                </div>
              </div>
              <ChevronDown
                className={`w-4 h-4 text-[#94A3B8] shrink-0 transition-transform ${
                  openSection === 'sync' ? 'rotate-180' : ''
                }`}
              />
            </button>

            <AnimatePresence initial={false}>
              {openSection === 'sync' && (
                <motion.div
                  initial={{ opacity: 0, y: -4 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -4 }}
                  transition={{ duration: 0.14 }}
                  className="bg-[#F8FAFC] dark:bg-white/[0.02] border-t border-black/[0.05] dark:border-white/[0.06] px-4 py-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
                >
                  <div className="text-xs text-[#475569] dark:text-[#94A3B8] space-y-0.5">
                    <div>
                      {t.lastSyncLabel}{' '}
                      <span className="font-mono font-medium text-[#0F172A] dark:text-white">
                        {lastSyncAt}
                      </span>
                    </div>
                    <div>
                      {pendingServerDiffs > 0
                        ? tr(
                            lang,
                            `${pendingServerDiffs} mise(s) à jour en attente de la scolarité.`,
                            `${pendingServerDiffs} schedule update(s) ready to sync.`,
                            `${pendingServerDiffs} تحديثات جديدة متوفرة من الإدارة.`,
                          )
                        : tr(
                            lang,
                            'Votre emploi du temps local est à jour.',
                            'Your local timetable is up to date.',
                            'جدولك المحلي محدث بالكامل.',
                          )}
                    </div>
                  </div>

                  <button
                    type="button"
                    onClick={syncNow}
                    className="min-h-[36px] px-3.5 rounded-[10px] bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold shrink-0 transition-colors self-start sm:self-auto"
                  >
                    {tr(lang, 'Actualiser maintenant', 'Refresh now', 'تحديث الآن')}
                  </button>
                </motion.div>
              )}
            </AnimatePresence>
          </div>
        </div>
      </div>

      {/* Group 2: Assistance & Information (Click-to-Expand) */}
      <div className="space-y-2">
        <h2 className="text-[11px] font-semibold uppercase tracking-wider text-[#64748B] dark:text-[#94A3B8] px-1">
          {tr(lang, 'Assistance & Informations', 'Support & Information', 'الدعم والمعلومات')}
        </h2>

        <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
          {/* 1. Centre d'aide (FAQ) */}
          <div>
            <button
              type="button"
              aria-expanded={openSection === 'faq'}
              onClick={() => toggleSection('faq')}
              className="w-full px-4 py-3.5 flex items-center justify-between gap-3 text-start min-h-[56px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.02] transition-colors"
            >
              <div className="flex items-center gap-3">
                <HelpCircle className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0" />
                <div>
                  <div className="font-medium text-sm text-[#0F172A] dark:text-white">
                    {tr(lang, 'Centre d’aide (FAQ)', 'Help Center (FAQ)', 'مركز المساعدة (الأسئلة الشائعة)')}
                  </div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                    {tr(
                      lang,
                      'Réponses aux questions courantes',
                      'Answers to common questions',
                      'إجابات عن الاستفسارات المتكررة',
                    )}
                  </div>
                </div>
              </div>
              <ChevronDown
                className={`w-4 h-4 text-[#94A3B8] transition-transform ${
                  openSection === 'faq' ? 'rotate-180' : ''
                }`}
              />
            </button>

            <AnimatePresence initial={false}>
              {openSection === 'faq' && (
                <motion.div
                  initial={{ opacity: 0, y: -4 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -4 }}
                  transition={{ duration: 0.14 }}
                  className="bg-[#F8FAFC] dark:bg-white/[0.02] border-t border-black/[0.05] dark:border-white/[0.06] divide-y divide-black/[0.05] dark:divide-white/[0.06]"
                >
                  {FSO_FAQ_ITEMS.map((item) => {
                    const isOpen = openFaqId === item.id;
                    return (
                      <div key={item.id}>
                        <button
                          type="button"
                          aria-expanded={isOpen}
                          onClick={() => setOpenFaqId(isOpen ? null : item.id)}
                          className="w-full px-4 py-3 text-start flex items-center justify-between gap-2 text-xs font-semibold text-[#0F172A] dark:text-[#F1F5F9]"
                        >
                          <span>{tr(lang, item.qFr, item.qEn, item.qAr)}</span>
                          <ChevronDown
                            className={`w-3.5 h-3.5 text-[#94A3B8] shrink-0 transition-transform ${
                              isOpen ? 'rotate-180' : ''
                            }`}
                          />
                        </button>
                        <AnimatePresence initial={false}>
                          {isOpen && (
                            <motion.div
                              initial={{ opacity: 0, y: -2 }}
                              animate={{ opacity: 1, y: 0 }}
                              exit={{ opacity: 0, y: -2 }}
                              transition={{ duration: 0.12 }}
                              className="px-4 pb-3 text-xs leading-relaxed text-[#475569] dark:text-[#94A3B8]"
                            >
                              {tr(lang, item.aFr, item.aEn, item.aAr)}
                            </motion.div>
                          )}
                        </AnimatePresence>
                      </div>
                    );
                  })}
                </motion.div>
              )}
            </AnimatePresence>
          </div>

          {/* 2. Évaluer l'application */}
          <div>
            <button
              type="button"
              aria-expanded={openSection === 'feedback'}
              onClick={() => toggleSection('feedback')}
              className="w-full px-4 py-3.5 flex items-center justify-between gap-3 text-start min-h-[56px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.02] transition-colors"
            >
              <div className="flex items-center gap-3">
                <MessageSquareHeart className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0" />
                <div>
                  <div className="font-medium text-sm text-[#0F172A] dark:text-white">
                    {tr(lang, 'Évaluer l’application', 'Rate & review app', 'تقييم التطبيق والمقترحات')}
                  </div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                    {tr(
                      lang,
                      'Partager un avis ou une suggestion',
                      'Share feedback or a suggestion',
                      'شاركنا رأيك أو اقتراحك',
                    )}
                  </div>
                </div>
              </div>
              <ChevronDown
                className={`w-4 h-4 text-[#94A3B8] transition-transform ${
                  openSection === 'feedback' ? 'rotate-180' : ''
                }`}
              />
            </button>

            <AnimatePresence initial={false}>
              {openSection === 'feedback' && (
                <motion.form
                  initial={{ opacity: 0, y: -4 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -4 }}
                  transition={{ duration: 0.14 }}
                  onSubmit={handleSubmitFeedback}
                  className="bg-[#F8FAFC] dark:bg-white/[0.02] border-t border-black/[0.05] dark:border-white/[0.06] px-4 py-4 space-y-3 text-xs"
                >
                  <div className="flex items-center justify-between gap-2">
                    <span className="font-semibold text-[#0F172A] dark:text-[#F1F5F9]">
                      {tr(lang, 'Votre note', 'Your rating', 'تقييمك العام')}
                    </span>
                    <div className="flex items-center gap-1">
                      {[1, 2, 3, 4, 5].map((star) => (
                        <button
                          key={star}
                          type="button"
                          onClick={() => {
                            setRating(star);
                            setFeedbackSent(false);
                          }}
                          aria-label={`${star} / 5`}
                          className="p-1 rounded-md hover:scale-110 transition-transform"
                        >
                          <Star
                            className={`w-4 h-4 ${
                              star <= rating
                                ? 'fill-[#F59E0B] text-[#F59E0B]'
                                : 'text-[#CBD5E1] dark:text-[#334155]'
                            }`}
                          />
                        </button>
                      ))}
                    </div>
                  </div>

                  <div className="grid grid-cols-4 gap-1.5">
                    {(
                      [
                        { id: 'design', fr: 'Design', en: 'Design', ar: 'التصميم' },
                        { id: 'schedule', fr: 'Horaires', en: 'Schedule', ar: 'الجداول' },
                        { id: 'idea', fr: 'Idée', en: 'Idea', ar: 'فكرة' },
                        { id: 'bug', fr: 'Problème', en: 'Issue', ar: 'خلل' },
                      ] as const
                    ).map((cat) => (
                      <button
                        key={cat.id}
                        type="button"
                        onClick={() => {
                          setFeedbackTopic(cat.id);
                          setFeedbackSent(false);
                        }}
                        className={`min-h-[32px] px-2 rounded-lg border font-medium transition-colors ${
                          feedbackTopic === cat.id
                            ? 'bg-[#1A73E8] border-[#1A73E8] text-white'
                            : 'bg-white dark:bg-[#11151D] border-black/[0.08] dark:border-white/[0.08] text-[#475569] dark:text-[#CBD5E1]'
                        }`}
                      >
                        {tr(lang, cat.fr, cat.en, cat.ar)}
                      </button>
                    ))}
                  </div>

                  <textarea
                    rows={3}
                    value={feedbackText}
                    onChange={(e) => {
                      setFeedbackText(e.target.value);
                      setFeedbackSent(false);
                    }}
                    placeholder={tr(
                      lang,
                      'Partagez votre avis ou ce que vous aimeriez améliorer…',
                      'Share your review or what you would like to improve…',
                      'اكتب رأيك أو ما تود إضافته في التطبيق…',
                    )}
                    className="w-full p-3 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs focus:outline-none focus:border-[#1A73E8]"
                  />

                  <button
                    type="submit"
                    className="w-full min-h-[40px] px-4 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white font-semibold flex items-center justify-center gap-2 transition-colors"
                  >
                    {feedbackSent ? (
                      <>
                        <CheckCircle2 className="w-4 h-4" />
                        <span>{tr(lang, 'Avis enregistré', 'Review saved', 'تم إرسال الرأي')}</span>
                      </>
                    ) : (
                      <>
                        <Send className="w-3.5 h-3.5" />
                        <span>{tr(lang, 'Envoyer mon avis', 'Submit review', 'إرسال التقييم')}</span>
                      </>
                    )}
                  </button>
                </motion.form>
              )}
            </AnimatePresence>
          </div>

          {/* 3. Assistance technique */}
          <div>
            <button
              type="button"
              aria-expanded={openSection === 'contact'}
              onClick={() => toggleSection('contact')}
              className="w-full px-4 py-3.5 flex items-center justify-between gap-3 text-start min-h-[56px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.02] transition-colors"
            >
              <div className="flex items-center gap-3">
                <Mail className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0" />
                <div>
                  <div className="font-medium text-sm text-[#0F172A] dark:text-white">
                    {tr(lang, 'Assistance technique', 'Technical support', 'الدعم التقني والتواصل')}
                  </div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                    {tr(
                      lang,
                      'Écrire directement aux développeurs',
                      'Contact the development team',
                      'مراسلة فريق تطوير التطبيق',
                    )}
                  </div>
                </div>
              </div>
              <ChevronDown
                className={`w-4 h-4 text-[#94A3B8] transition-transform ${
                  openSection === 'contact' ? 'rotate-180' : ''
                }`}
              />
            </button>

            <AnimatePresence initial={false}>
              {openSection === 'contact' && (
                <motion.form
                  initial={{ opacity: 0, y: -4 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -4 }}
                  transition={{ duration: 0.14 }}
                  onSubmit={handleSendContact}
                  className="bg-[#F8FAFC] dark:bg-white/[0.02] border-t border-black/[0.05] dark:border-white/[0.06] px-4 py-4 space-y-3 text-xs"
                >
                  <p className="text-[#475569] dark:text-[#94A3B8] leading-relaxed">
                    {tr(
                      lang,
                      'Une remarque technique, une correction à signaler ou une proposition ? Écrivez directement à l’équipe qui a conçu l’application.',
                      'Spotted a bug, have a suggestion, or want to reach out? Write directly to the team who built the app.',
                      'هل لاحظت خللاً تقنياً أو لديك فكرة للتعاون معنا؟ تواصل مباشرة مع فريق إنشاء التطبيق.',
                    )}
                  </p>

                  <div className="flex items-center justify-between gap-2 py-2 px-3 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.07] dark:border-white/[0.08]">
                    <a
                      href="mailto:contact@ump-fso.app"
                      className="flex items-center gap-2 font-mono font-medium text-[#1A73E8] dark:text-[#60A5FA] hover:underline truncate"
                    >
                      <Mail className="w-3.5 h-3.5 shrink-0" />
                      <span>contact@ump-fso.app</span>
                    </a>
                    <button
                      type="button"
                      onClick={() => handleCopy('contact@ump-fso.app', 'E-mail', 'Email', 'البريد')}
                      aria-label={tr(lang, 'Copier l’adresse e-mail', 'Copy email address', 'نسخ البريد')}
                      className="p-1.5 rounded-lg hover:bg-black/[0.05] dark:hover:bg-white/[0.05] text-[#64748B] shrink-0"
                    >
                      <Copy className="w-3.5 h-3.5" />
                    </button>
                  </div>

                  <input
                    type="text"
                    value={contactSubject}
                    onChange={(e) => setContactSubject(e.target.value)}
                    placeholder={tr(lang, 'Sujet', 'Subject', 'الموضوع')}
                    className="w-full min-h-[38px] px-3 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs focus:outline-none focus:border-[#1A73E8]"
                  />

                  <textarea
                    rows={3}
                    required
                    value={contactMessage}
                    onChange={(e) => setContactMessage(e.target.value)}
                    placeholder={tr(
                      lang,
                      'Votre message à l’équipe…',
                      'Your message to the team…',
                      'اكتب رسالتك لفريق التطوير…',
                    )}
                    className="w-full p-3 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs focus:outline-none focus:border-[#1A73E8]"
                  />

                  <button
                    type="submit"
                    className="w-full min-h-[40px] px-4 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white font-semibold flex items-center justify-center gap-2 transition-colors"
                  >
                    <Send className="w-3.5 h-3.5" />
                    <span>{tr(lang, 'Envoyer le message', 'Send message', 'إرسال الرسالة')}</span>
                  </button>
                </motion.form>
              )}
            </AnimatePresence>
          </div>

          {/* 4. Confidentialité & données */}
          <div>
            <button
              type="button"
              aria-expanded={openSection === 'about'}
              onClick={() => toggleSection('about')}
              className="w-full px-4 py-3.5 flex items-center justify-between gap-3 text-start min-h-[56px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.02] transition-colors"
            >
              <div className="flex items-center gap-3">
                <Info className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0" />
                <div>
                  <div className="font-medium text-sm text-[#0F172A] dark:text-white">
                    {tr(lang, 'Confidentialité & données', 'Privacy & data', 'الخصوصية وحفظ البيانات')}
                  </div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                    {tr(
                      lang,
                      'Stockage local sans suivi ni compte',
                      'Local-only storage with zero tracking',
                      'حفظ محلي على جهازك بدون تتبع',
                    )}
                  </div>
                </div>
              </div>
              <ChevronDown
                className={`w-4 h-4 text-[#94A3B8] transition-transform ${
                  openSection === 'about' ? 'rotate-180' : ''
                }`}
              />
            </button>

            <AnimatePresence initial={false}>
              {openSection === 'about' && (
                <motion.div
                  initial={{ opacity: 0, y: -4 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -4 }}
                  transition={{ duration: 0.14 }}
                  className="bg-[#F8FAFC] dark:bg-white/[0.02] border-t border-black/[0.05] dark:border-white/[0.06] px-4 py-3.5 text-xs leading-relaxed text-[#475569] dark:text-[#94A3B8]"
                >
                  <p>
                    {tr(
                      lang,
                      'Votre parcours académique (filière, semestre, groupe), vos préférences d’affichage et vos rappels sont enregistrés localement sur votre appareil, sans création de compte ni collecte de données personnelles.',
                      'Your academic track (program, semester, group), display preferences, and reminders are saved locally on your device with no account required and zero personal data collection.',
                      'يتم حفظ اختياراتك الدراسية (المسلك، الفصل، الفوج) وإعدادات المظهر والتذكيرات محلياً على جهازك فقط دون الحاجة إلى إنشاء حساب أو جمع أي بيانات شخصية.',
                    )}
                  </p>
                </motion.div>
              )}
            </AnimatePresence>
          </div>
        </div>
      </div>
    </div>
  );
};
