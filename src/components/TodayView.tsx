import React, { useEffect, useMemo, useRef, useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import { Bell, Check, ChevronRight, Clock, Languages, MapPin } from 'lucide-react';
import { useFso } from '../context/FsoContext';
import {
  FSO_AMPHI_IMAGE,
  FSO_CAMPUS_IMAGE,
  FSO_LAB_IMAGE,
  FSO_TD_IMAGE,
} from '../data/fsoSeed';
import {
  DAYS_I18N,
  getModuleLabel,
  getRoomLabel,
  getSessionTypeLabel,
  tr,
} from '../data/i18n';
import { AppLanguage, FsoSession, FsoSessionType } from '../types/fso';
import {
  formatCountdown,
  formatFsoHour,
  getCurrentHourFloat,
  getNextOrCurrentSession,
  getTodayDayIndex,
} from '../utils/fsoTime';

interface TodayViewProps {
  onOpenSession: (session: FsoSession) => void;
}

export const TodayView: React.FC<TodayViewProps> = ({ onOpenSession }) => {
  const { studentSessions, rooms, prefs, t, updatePrefs } = useFso();
  const [now, setNow] = useState<Date>(() => new Date());
  const [heroError, setHeroError] = useState(false);
  const [typeFilter, setTypeFilter] = useState<'ALL' | FsoSessionType>('ALL');
  const [langMenuOpen, setLangMenuOpen] = useState(false);
  const langMenuRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const id = setInterval(() => setNow(new Date()), 30000);
    return () => clearInterval(id);
  }, []);

  useEffect(() => {
    setHeroError(false);
  }, [typeFilter]);

  useEffect(() => {
    if (!langMenuOpen) return;
    const onPointerDown = (e: PointerEvent) => {
      if (langMenuRef.current && !langMenuRef.current.contains(e.target as Node)) {
        setLangMenuOpen(false);
      }
    };
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setLangMenuOpen(false);
    };
    document.addEventListener('pointerdown', onPointerDown);
    document.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('pointerdown', onPointerDown);
      document.removeEventListener('keydown', onKeyDown);
    };
  }, [langMenuOpen]);

  const todayIdx = getTodayDayIndex(now);
  const isSunday = todayIdx === -1;
  const displayDayIdx = todayIdx >= 0 ? todayIdx : 0;
  const dayNames = DAYS_I18N[prefs.language];

  const scopedSessions = useMemo(
    () =>
      typeFilter === 'ALL'
        ? studentSessions
        : studentSessions.filter((s) => s.type === typeFilter),
    [studentSessions, typeFilter],
  );

  const todayAllSessions = useMemo(
    () =>
      studentSessions
        .filter((s) => s.dayIndex === displayDayIdx)
        .sort((a, b) => a.startHour - b.startHour),
    [studentSessions, displayDayIdx],
  );

  const filteredSessions = useMemo(
    () =>
      typeFilter === 'ALL'
        ? todayAllSessions
        : todayAllSessions.filter((s) => s.type === typeFilter),
    [todayAllSessions, typeFilter],
  );

  const nextInfo = getNextOrCurrentSession(scopedSessions, now);
  const nextRoom = nextInfo.session
    ? rooms.find((r) => r.id === nextInfo.session!.roomId)
    : undefined;

  const heroMedia = useMemo(() => {
    const lang = prefs.language;
    switch (typeFilter) {
      case 'Cours':
        return {
          src: FSO_AMPHI_IMAGE,
          alt: tr(
            lang,
            'Amphithéâtre · Cours magistraux',
            'Lecture Hall · Lectures',
            'المدرج · المحاضرات',
          ),
          contextLabel: t.typeCours,
        };
      case 'TD':
        return {
          src: FSO_TD_IMAGE,
          alt: tr(
            lang,
            'Salle de TD · Travaux dirigés',
            'Tutorial Room · Seminars',
            'قاعة الأشغال الموجهة',
          ),
          contextLabel: t.typeTD,
        };
      case 'TP':
        return {
          src: FSO_LAB_IMAGE,
          alt: tr(
            lang,
            'Laboratoire · Travaux pratiques',
            'Science Lab · Practicals',
            'المختبر · الأشغال التطبيقية',
          ),
          contextLabel: t.typeTP,
        };
      default:
        return {
          src: FSO_CAMPUS_IMAGE,
          alt: tr(lang, 'Campus FSO Oujda', 'FSO Oujda Campus', 'كلية العلوم وجدة'),
          contextLabel: null,
        };
    }
  }, [typeFilter, prefs.language, t.typeCours, t.typeTD, t.typeTP]);

  const currentProgressPct = useMemo(() => {
    if (nextInfo.state !== 'current' || !nextInfo.session) return 0;
    const nowH = getCurrentHourFloat(now);
    const total = nextInfo.session.endHour - nextInfo.session.startHour;
    if (total <= 0) return 0;
    return Math.min(100, Math.max(4, ((nowH - nextInfo.session.startHour) / total) * 100));
  }, [nextInfo, now]);

  const filterTabs: { id: 'ALL' | FsoSessionType; label: string }[] = [
    { id: 'ALL', label: t.filterAll },
    { id: 'Cours', label: t.typeCours },
    { id: 'TD', label: t.typeTD },
    { id: 'TP', label: t.typeTP },
  ];

  return (
    <div className="space-y-5">
      {/* Seamless Atmospheric Hero Zone (Crisp Photography + Clean Bottom Dissolve) */}
      <div className="relative isolate z-0 -mx-4 sm:-mx-6 -mt-5 lg:-mt-7 px-4 sm:px-6 pt-5 lg:pt-7 pb-2 overflow-x-clip">
        <div
          aria-hidden="true"
          className="absolute inset-x-0 top-0 h-[335px] sm:h-[375px] pointer-events-none select-none overflow-hidden"
        >
          {!heroError && (
            <AnimatePresence initial={false}>
              <motion.img
                key={typeFilter}
                src={heroMedia.src}
                alt={heroMedia.alt}
                referrerPolicy="no-referrer"
                onError={() => setHeroError(true)}
                initial={{ opacity: 0, scale: 1.02 }}
                animate={{ opacity: 1, scale: 1 }}
                exit={{ opacity: 0 }}
                transition={{ duration: 0.32, ease: [0.16, 1, 0.3, 1] }}
                style={{
                  WebkitMaskImage:
                    'linear-gradient(to bottom, rgba(0,0,0,1) 0%, rgba(0,0,0,0.96) 62%, transparent 96%)',
                  maskImage:
                    'linear-gradient(to bottom, rgba(0,0,0,1) 0%, rgba(0,0,0,0.96) 62%, transparent 96%)',
                }}
                className="absolute inset-0 w-full h-full object-cover saturate-[1.18] contrast-[1.06] dark:opacity-85"
              />
            </AnimatePresence>
          )}
          {/* Seamless corner readability feather (faded vertically to transparent so zero horizontal edge appears) */}
          <div
            style={{
              WebkitMaskImage: 'linear-gradient(to bottom, rgba(0,0,0,1) 20%, transparent 100%)',
              maskImage: 'linear-gradient(to bottom, rgba(0,0,0,1) 20%, transparent 100%)',
            }}
            className="absolute inset-x-0 top-0 h-40 bg-gradient-to-r from-[#F5F6F8]/62 via-[#F5F6F8]/14 via-46% to-transparent dark:from-[#090B0F]/68 dark:via-[#090B0F]/22 dark:to-transparent"
          />
          {/* Clean bottom-only dissolve into page canvas (zero upper white veil) */}
          <div className="absolute inset-0 bg-gradient-to-b from-transparent via-transparent via-56% to-[#F5F6F8] to-94% dark:from-transparent dark:via-transparent dark:via-56% dark:to-[#090B0F] dark:to-94%" />
        </div>

        <div className="relative z-10 space-y-5">
          {/* Editorial Top Header + Blended Language Switcher */}
          <div className="flex items-start justify-between gap-3 relative z-20 pt-0.5">
            <div className="min-w-0">
              <motion.h1
                initial={{ opacity: 0, y: 6 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ duration: 0.25, ease: [0.16, 1, 0.3, 1] }}
                className="font-display font-bold text-[26px] sm:text-[28px] tracking-tight text-[#0F172A] dark:text-white leading-tight drop-shadow-[0_1px_1px_rgba(255,255,255,0.45)] dark:drop-shadow-none"
              >
                {t.todayWelcomeMorning}
              </motion.h1>
              <p className="text-xs text-[#1E293B] dark:text-[#E2E8F0] mt-1 font-semibold tabular-nums">
                {dayNames[displayDayIdx]} · {prefs.filiere} {prefs.semestre} · {prefs.groupe}
              </p>
            </div>

            <div ref={langMenuRef} className="relative shrink-0 pt-0.5">
              <button
                type="button"
                onClick={() => setLangMenuOpen((v) => !v)}
                aria-haspopup="menu"
                aria-expanded={langMenuOpen}
                aria-label={t.languageLabel}
                className={`h-9 px-2.5 rounded-xl backdrop-blur-md border flex items-center gap-1.5 text-xs font-medium transition-colors shadow-2xs ${
                  langMenuOpen
                    ? 'bg-white/95 dark:bg-[#11151D]/95 border-[#1A73E8] text-[#1A73E8] dark:text-[#60A5FA]'
                    : 'bg-white/88 dark:bg-[#11151D]/82 border-black/[0.08] dark:border-white/[0.1] text-[#0F172A] dark:text-[#E2E8F0] hover:bg-white dark:hover:bg-[#11151D]'
                }`}
              >
                <Languages className="w-4 h-4 text-[#1A73E8] dark:text-[#60A5FA]" />
                <span className="font-mono text-[11px] font-semibold uppercase">
                  {prefs.language}
                </span>
              </button>

              <AnimatePresence>
                {langMenuOpen && (
                  <motion.div
                    role="menu"
                    initial={{ opacity: 0, y: -4, scale: 0.97 }}
                    animate={{ opacity: 1, y: 0, scale: 1 }}
                    exit={{ opacity: 0, y: -4, scale: 0.97 }}
                    transition={{ duration: 0.14, ease: [0.16, 1, 0.3, 1] }}
                    className="absolute end-0 mt-1.5 w-36 rounded-xl bg-white/92 dark:bg-[#161B26]/92 backdrop-blur-2xl border border-black/[0.07] dark:border-white/[0.1] shadow-lg p-1 z-40"
                  >
                    {(
                      [
                        { id: 'fr', label: 'Français', code: 'FR' },
                        { id: 'en', label: 'English', code: 'EN' },
                        { id: 'ar', label: 'العربية', code: 'AR' },
                      ] as { id: AppLanguage; label: string; code: string }[]
                    ).map((item) => {
                      const active = prefs.language === item.id;
                      return (
                        <button
                          key={item.id}
                          type="button"
                          role="menuitemradio"
                          aria-checked={active}
                          onClick={() => {
                            updatePrefs({ language: item.id });
                            setLangMenuOpen(false);
                          }}
                          className={`w-full px-2.5 py-2 rounded-lg flex items-center justify-between gap-2 text-xs transition-colors ${
                            active
                              ? 'bg-black/[0.05] dark:bg-white/[0.08] text-[#1A73E8] dark:text-[#60A5FA] font-semibold'
                              : 'text-[#0F172A] dark:text-[#F1F5F9] hover:bg-black/[0.04] dark:hover:bg-white/[0.05] font-medium'
                          }`}
                        >
                          <span className="flex items-center gap-2">
                            <span className="font-mono text-[10px] text-[#64748B] dark:text-[#94A3B8]">
                              {item.code}
                            </span>
                            <span>{item.label}</span>
                          </span>
                          {active && <Check className="w-3.5 h-3.5 shrink-0" />}
                        </button>
                      );
                    })}
                  </motion.div>
                )}
              </AnimatePresence>
            </div>
          </div>

          {/* Lowered Spotlight Card so crisp hero photography is clearly showcased above */}
          <div className="pt-24 sm:pt-28">
            <div className="rounded-2xl bg-white/92 dark:bg-[#11151D]/92 backdrop-blur-xl border border-black/[0.06] dark:border-white/[0.08] shadow-[0_10px_28px_rgba(15,23,42,0.06)] dark:shadow-none p-4 sm:p-5 space-y-2 transition-colors">
              <div className="flex items-center justify-between gap-3 text-[11px] font-medium text-[#475569] dark:text-[#94A3B8]">
                <span className="truncate">
                  {heroMedia.contextLabel ? `${heroMedia.contextLabel} · ` : ''}
                  {nextInfo.state === 'current'
                    ? t.currentCourseLabel
                    : nextInfo.session
                    ? t.nextCourseLabel
                    : t.noMoreCoursesToday}{' '}
                  · {nextInfo.session ? dayNames[nextInfo.session.dayIndex] : dayNames[displayDayIdx]}
                </span>

                {nextInfo.session && (
                  <span className="font-mono tabular-nums font-semibold text-[#1A73E8] dark:text-[#60A5FA] shrink-0">
                    {nextInfo.state === 'current' ? t.endsIn : t.startsIn}{' '}
                    {formatCountdown(nextInfo.minutesDelta, prefs.language)}
                  </span>
                )}
              </div>

              {nextInfo.session ? (
                <button
                  type="button"
                  onClick={() => onOpenSession(nextInfo.session!)}
                  className="w-full text-start group flex items-end justify-between gap-3"
                >
                  <div className="min-w-0 flex-1">
                    <div className="font-display font-bold text-lg sm:text-[21px] tracking-tight leading-snug text-[#0F172A] dark:text-white group-hover:underline truncate">
                      {getModuleLabel(nextInfo.session, prefs.language)}
                    </div>
                    <div className="mt-1 flex flex-wrap items-center gap-x-3.5 gap-y-1 text-xs text-[#475569] dark:text-[#CBD5E1]">
                      <span className="font-mono tabular-nums flex items-center gap-1.5">
                        <Clock className="w-3.5 h-3.5 text-[#64748B] dark:text-[#94A3B8]" />
                        {formatFsoHour(nextInfo.session.startHour)} –{' '}
                        {formatFsoHour(nextInfo.session.endHour)}
                      </span>
                      <span className="flex items-center gap-1.5">
                        <MapPin className="w-3.5 h-3.5 text-[#64748B] dark:text-[#94A3B8]" />
                        {getRoomLabel(nextRoom, prefs.language)}
                      </span>
                    </div>

                    {nextInfo.state === 'current' && (
                      <div className="mt-2.5 h-1 w-full max-w-xs rounded-full bg-black/[0.08] dark:bg-white/[0.15] overflow-hidden">
                        <div
                          className="h-full rounded-full bg-[#1A73E8] dark:bg-[#60A5FA] transition-all duration-500"
                          style={{ width: `${currentProgressPct}%` }}
                        />
                      </div>
                    )}
                  </div>
                  <ChevronRight className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0 mb-0.5 rtl:rotate-180" />
                </button>
              ) : (
                <p className="text-sm text-[#475569] dark:text-[#94A3B8]">{t.noSessionsDay}</p>
              )}
            </div>
          </div>
        </div>
      </div>

      {/* Agenda Section Header + Segmented Type Switch */}
      <div className="relative z-10 space-y-3">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2.5">
          <div className="flex items-baseline justify-between gap-2">
            <h2 className="font-display font-semibold text-base tracking-tight text-[#0F172A] dark:text-white">
              {isSunday
                ? t.sundayPreviewLabel
                : `${t.todaySessionsTitle} · ${dayNames[displayDayIdx]}`}
            </h2>
            <span className="text-xs font-mono tabular-nums text-[#64748B] dark:text-[#94A3B8]">
              {filteredSessions.length}
            </span>
          </div>

          <div className="grid grid-cols-4 sm:inline-flex items-center p-0.5 rounded-[10px] bg-[#E8ECF2] dark:bg-[#161B26] border border-black/[0.04] dark:border-white/[0.05]">
            {filterTabs.map((tab) => {
              const active = typeFilter === tab.id;
              return (
                <button
                  key={tab.id}
                  type="button"
                  onClick={() => setTypeFilter(tab.id)}
                  className={`relative min-h-[32px] px-3 rounded-[8px] text-xs font-medium transition-colors whitespace-nowrap ${
                    active
                      ? 'text-[#0F172A] dark:text-white font-semibold'
                      : 'text-[#64748B] dark:text-[#94A3B8] hover:text-[#0F172A] dark:hover:text-white'
                  }`}
                >
                  {active && (
                    <motion.div
                      layoutId="todayFilterPill"
                      transition={{ type: 'spring', stiffness: 500, damping: 38 }}
                      className="absolute inset-0 rounded-[8px] bg-white dark:bg-[#252C3B] shadow-2xs"
                    />
                  )}
                  <span className="relative">{tab.label}</span>
                </button>
              );
            })}
          </div>
        </div>

        {/* Single-Surface Time-Rail Schedule List */}
        <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
          {filteredSessions.length === 0 ? (
            <div className="py-10 px-4 text-center text-sm text-[#64748B] dark:text-[#94A3B8]">
              {t.noSessionsDay}
            </div>
          ) : (
            filteredSessions.map((sess) => {
              const room = rooms.find((r) => r.id === sess.roomId);
              const cancelled = sess.status === 'cancelled';
              const changed = sess.status === 'room_changed';

              const railColor = cancelled
                ? 'bg-[#DC2626]'
                : changed
                ? 'bg-[#D97706]'
                : sess.type === 'Cours'
                ? 'bg-[#1A73E8]'
                : sess.type === 'TD'
                ? 'bg-[#0D9488]'
                : 'bg-[#7C3AED]';

              return (
                <button
                  key={sess.id}
                  type="button"
                  onClick={() => onOpenSession(sess)}
                  className="w-full text-start px-4 py-3.5 flex items-center gap-3.5 min-h-[68px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.025] active:bg-[#F1F5F9] dark:active:bg-white/[0.04] transition-colors"
                >
                  {/* Time Rail */}
                  <div className="w-[50px] shrink-0 font-mono tabular-nums text-end leading-tight">
                    <div
                      className={`text-xs font-semibold ${
                        cancelled
                          ? 'text-[#DC2626] dark:text-[#FCA5A5]'
                          : 'text-[#0F172A] dark:text-white'
                      }`}
                    >
                      {formatFsoHour(sess.startHour)}
                    </div>
                    <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                      {formatFsoHour(sess.endHour)}
                    </div>
                  </div>

                  {/* Semantic Track Indicator */}
                  <div className={`w-[2.5px] h-9 rounded-full shrink-0 ${railColor}`} />

                  {/* Session Details */}
                  <div className="min-w-0 flex-1">
                    <div
                      className={`font-display font-semibold text-sm sm:text-[15px] truncate ${
                        cancelled
                          ? 'line-through text-[#64748B] dark:text-[#94A3B8]'
                          : 'text-[#0F172A] dark:text-white'
                      }`}
                    >
                      {getModuleLabel(sess, prefs.language)}
                    </div>

                    <div className="flex flex-wrap items-center gap-x-1.5 text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                      <span className="truncate">{getRoomLabel(room, prefs.language)}</span>
                      <span aria-hidden="true">·</span>
                      <span>{getSessionTypeLabel(sess.type, t)}</span>
                      {changed && (
                        <>
                          <span aria-hidden="true">·</span>
                          <span className="font-medium text-[#B45309] dark:text-[#FCD34D]">
                            {t.roomChangedTag}
                          </span>
                        </>
                      )}
                      {cancelled && (
                        <>
                          <span aria-hidden="true">·</span>
                          <span className="font-medium text-[#DC2626] dark:text-[#FCA5A5]">
                            {t.cancelledTag}
                          </span>
                        </>
                      )}
                    </div>
                  </div>

                  <div className="flex items-center gap-2 shrink-0 text-[#94A3B8]">
                    {sess.reminderEnabled && !cancelled && (
                      <Bell className="w-3.5 h-3.5 text-[#1A73E8] dark:text-[#60A5FA]" />
                    )}
                    <ChevronRight className="w-4 h-4 rtl:rotate-180" />
                  </div>
                </button>
              );
            })
          )}
        </div>
      </div>
    </div>
  );
};
