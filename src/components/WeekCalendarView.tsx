import React, { useEffect, useMemo, useRef, useState } from 'react';
import { AnimatePresence, motion, PanInfo } from 'motion/react';
import { Bell, ChevronLeft, ChevronRight, Download, Printer, Search, X } from 'lucide-react';
import { useFso } from '../context/FsoContext';
import {
  DAYS_I18N,
  DAYS_SHORT_I18N,
  getModuleLabel,
  getRoomLabel,
  getSessionTypeLabel,
  tr,
} from '../data/i18n';
import { FsoSession, WeekViewMode } from '../types/fso';
import { downloadFsoICal } from '../utils/fsoExport';
import { formatFsoHour, getCurrentHourFloat, getTodayDayIndex } from '../utils/fsoTime';
import { SearchView } from './SearchView';

interface WeekCalendarViewProps {
  onOpenSession: (session: FsoSession) => void;
  searchOpen: boolean;
  onToggleSearch: (open: boolean) => void;
  searchQuery: string;
  onSearchQueryChange: (q: string) => void;
}

export const WeekCalendarView: React.FC<WeekCalendarViewProps> = ({
  onOpenSession,
  searchOpen,
  onToggleSearch,
  searchQuery,
  onSearchQueryChange,
}) => {
  const { studentSessions, rooms, prefs, t } = useFso();

  const todayIdx = getTodayDayIndex();
  const [mode, setMode] = useState<WeekViewMode>('grid');
  const [selectedDayIdx, setSelectedDayIdx] = useState(() => (todayIdx >= 0 ? todayIdx : 0));
  const gridScrollRef = useRef<HTMLDivElement>(null);
  const todayColHeaderRef = useRef<HTMLDivElement>(null);

  const [calMonth, setCalMonth] = useState(() => {
    const d = new Date();
    return new Date(d.getFullYear(), d.getMonth(), 1);
  });
  const [selectedDateNum, setSelectedDateNum] = useState(() => new Date().getDate());

  useEffect(() => {
    if (searchOpen || mode !== 'grid' || todayIdx < 0) return;
    const raf = window.requestAnimationFrame(() => {
      const container = gridScrollRef.current;
      const target = todayColHeaderRef.current;
      if (container && target && container.scrollWidth > container.clientWidth + 4) {
        target.scrollIntoView({ behavior: 'smooth', inline: 'center', block: 'nearest' });
      }
    });
    return () => window.cancelAnimationFrame(raf);
  }, [mode, searchOpen, todayIdx]);

  const dayNames = DAYS_I18N[prefs.language];
  const dayShort = DAYS_SHORT_I18N[prefs.language];
  const hours = [8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18];

  const nowHour = getCurrentHourFloat();
  const showNowLine = todayIdx >= 0 && nowHour >= 8 && nowHour <= 19;
  const nowLineTopPx = (nowHour - 8) * 52;

  const monthMeta = useMemo(() => {
    const year = calMonth.getFullYear();
    const month = calMonth.getMonth();
    const totalDays = new Date(year, month + 1, 0).getDate();
    const firstJsDay = new Date(year, month, 1).getDay();
    const leadingBlanks = (firstJsDay + 6) % 7;
    const locale = prefs.language === 'ar' ? 'ar-MA' : prefs.language === 'en' ? 'en-US' : 'fr-FR';
    const label = calMonth.toLocaleDateString(locale, {
      month: 'long',
      year: 'numeric',
    });
    return { year, month, totalDays, leadingBlanks, label };
  }, [calMonth, prefs.language]);

  const selectedCalDayIdx = useMemo(() => {
    const dt = new Date(monthMeta.year, monthMeta.month, selectedDateNum);
    const d = dt.getDay();
    return d === 0 ? -1 : d - 1;
  }, [monthMeta, selectedDateNum]);

  const gridBlockStyle = (sess: FsoSession) => {
    if (sess.status === 'cancelled') {
      return 'bg-[#FEF2F2] dark:bg-[#450A0A]/55 text-[#991B1B] dark:text-[#FCA5A5] border-s-2 border-s-[#DC2626]';
    }
    if (sess.status === 'room_changed') {
      return 'bg-[#FFFBEB] dark:bg-[#451A03]/50 text-[#92400E] dark:text-[#FCD34D] border-s-2 border-s-[#D97706]';
    }
    if (sess.type === 'Cours') {
      return 'bg-[#EFF6FF] dark:bg-[#1E3A5F]/60 text-[#1E40AF] dark:text-[#93C5FD] border-s-2 border-s-[#1A73E8]';
    }
    if (sess.type === 'TD') {
      return 'bg-[#F0FDFA] dark:bg-[#064E3B]/45 text-[#0F766E] dark:text-[#5EEAD4] border-s-2 border-s-[#0D9488]';
    }
    return 'bg-[#F5F3FF] dark:bg-[#4C1D95]/40 text-[#5B21B6] dark:text-[#DDD6FE] border-s-2 border-s-[#7C3AED]';
  };

  const getRailColor = (sess: FsoSession) => {
    if (sess.status === 'cancelled') return 'bg-[#DC2626]';
    if (sess.status === 'room_changed') return 'bg-[#D97706]';
    if (sess.type === 'Cours') return 'bg-[#1A73E8]';
    if (sess.type === 'TD') return 'bg-[#0D9488]';
    return 'bg-[#7C3AED]';
  };

  return (
    <div className="space-y-5">
      {/* Official Print Header (shown only when exporting PDF / printing) */}
      <div className="hidden print:block border-b border-slate-300 pb-3 mb-4">
        <div className="text-xs uppercase tracking-wider text-slate-600">
          {tr(
            prefs.language,
            'Université Mohammed Ier · Faculté des Sciences d’Oujda',
            'Mohammed First University · Faculty of Sciences of Oujda',
            'جامعة محمد الأول · كلية العلوم وجدة',
          )}
        </div>
        <h2 className="font-display font-bold text-xl text-slate-900 mt-0.5">
          {tr(
            prefs.language,
            'Emploi du temps officiel',
            'Official timetable',
            'الجدول الرسمي للحصص',
          )}{' '}
          · {prefs.filiere} {prefs.semestre} ({prefs.groupe})
        </h2>
      </div>

      {/* Editorial Header + Compact Segmented Toolbar */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 no-print">
        <div>
          <h1 className="font-display font-bold text-[26px] tracking-tight text-[#0F172A] dark:text-white leading-tight">
            {t.navWeek}
          </h1>
          <p className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-1 font-medium tabular-nums">
            {prefs.filiere} {prefs.semestre} · {prefs.groupe} · {studentSessions.length} {t.sessionsCountLabel}
          </p>
        </div>

        <div className="flex items-center gap-2 flex-wrap">
          <div className="inline-flex items-center p-0.5 bg-[#E8ECF2] dark:bg-[#161B26] border border-black/[0.04] dark:border-white/[0.05] rounded-[10px]">
            {(
              [
                { id: 'day', label: t.viewDay },
                { id: 'grid', label: t.viewGrid },
                { id: 'month', label: t.viewMonth },
              ] as { id: WeekViewMode; label: string }[]
            ).map((m) => {
              const active = !searchOpen && mode === m.id;
              return (
                <button
                  key={m.id}
                  type="button"
                  onClick={() => {
                    onToggleSearch(false);
                    setMode(m.id);
                  }}
                  className={`min-h-[32px] px-3 rounded-[8px] text-xs transition-colors ${
                    active
                      ? 'bg-white dark:bg-[#252C3B] text-[#0F172A] dark:text-white font-semibold shadow-2xs'
                      : 'text-[#64748B] dark:text-[#94A3B8] font-medium hover:text-[#0F172A] dark:hover:text-white'
                  }`}
                >
                  {m.label}
                </button>
              );
            })}
          </div>

          <button
            type="button"
            onClick={() => onToggleSearch(!searchOpen)}
            className={`min-h-[36px] px-3 rounded-[10px] border text-xs font-medium flex items-center gap-1.5 transition-colors ${
              searchOpen
                ? 'bg-[#0F172A] dark:bg-white border-transparent text-white dark:text-[#0F172A]'
                : 'bg-white dark:bg-[#11151D] border-black/[0.08] dark:border-white/[0.08] text-[#334155] dark:text-[#CBD5E1] hover:border-black/[0.18] dark:hover:border-white/[0.18]'
            }`}
          >
            {searchOpen ? <X className="w-3.5 h-3.5" /> : <Search className="w-3.5 h-3.5" />}
            <span>{t.navSearch}</span>
          </button>

          <button
            type="button"
            onClick={() => downloadFsoICal(studentSessions, rooms, prefs.language)}
            className="min-h-[36px] px-2.5 rounded-[10px] bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono font-medium text-[#334155] dark:text-[#CBD5E1] flex items-center gap-1.5 hover:border-black/[0.18] dark:hover:border-white/[0.18] transition-colors"
            title={tr(
              prefs.language,
              'Ajouter au calendrier (.ics)',
              'Add to calendar (.ics)',
              'إضافة إلى التقويم (.ics)',
            )}
          >
            <Download className="w-3.5 h-3.5" />
            <span>.ics</span>
          </button>

          <button
            type="button"
            onClick={() => window.print()}
            className="min-h-[36px] px-2.5 rounded-[10px] bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono font-medium text-[#334155] dark:text-[#CBD5E1] flex items-center gap-1.5 hover:border-black/[0.18] dark:hover:border-white/[0.18] transition-colors"
            title={tr(
              prefs.language,
              'Imprimer ou enregistrer en PDF',
              'Print or save as PDF',
              'طباعة أو حفظ بصيغة PDF',
            )}
          >
            <Printer className="w-3.5 h-3.5" />
            <span>PDF</span>
          </button>
        </div>
      </div>

      <AnimatePresence mode="wait">
        {searchOpen && (
          <motion.div
            key="planning-search-view"
            initial={{ opacity: 0, y: 6 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -4 }}
            transition={{ duration: 0.16 }}
          >
            <SearchView
              onOpenSession={onOpenSession}
              query={searchQuery}
              onQueryChange={onSearchQueryChange}
            />
          </motion.div>
        )}

        {/* MODE 1: DAY VIEW */}
        {!searchOpen && mode === 'day' && (
          <motion.div
            key="day-view"
            initial={{ opacity: 0, y: 6 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -4 }}
            transition={{ duration: 0.16 }}
            className="space-y-3"
          >
            <div className="grid grid-cols-6 gap-1.5">
              {dayShort.map((d, idx) => {
                const selected = selectedDayIdx === idx;
                const count = studentSessions.filter((s) => s.dayIndex === idx).length;
                return (
                  <button
                    key={d}
                    type="button"
                    onClick={() => setSelectedDayIdx(idx)}
                    className={`min-h-[48px] px-1.5 py-2 rounded-xl border text-center transition-colors ${
                      selected
                        ? 'bg-[#1A73E8] border-[#1A73E8] text-white font-semibold'
                        : 'bg-white dark:bg-[#11151D] border-black/[0.06] dark:border-white/[0.07] text-[#334155] dark:text-[#CBD5E1] hover:border-black/[0.16] dark:hover:border-white/[0.16]'
                    }`}
                  >
                    <div className="text-[11px] truncate">{d}</div>
                    <div
                      className={`text-[11px] font-mono tabular-nums mt-0.5 ${
                        selected ? 'text-white/90' : 'text-[#64748B] dark:text-[#94A3B8]'
                      }`}
                    >
                      {count}
                    </div>
                  </button>
                );
              })}
            </div>

            <motion.div
              drag="x"
              dragConstraints={{ left: 0, right: 0 }}
              dragElastic={0.18}
              onDragEnd={(_e, info: PanInfo) => {
                const isAr = prefs.language === 'ar';
                if (info.offset.x < -55) {
                  setSelectedDayIdx((d) => (isAr ? Math.max(0, d - 1) : Math.min(5, d + 1)));
                } else if (info.offset.x > 55) {
                  setSelectedDayIdx((d) => (isAr ? Math.min(5, d + 1) : Math.max(0, d - 1)));
                }
              }}
              className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden touch-pan-y"
            >
              <div className="px-4 py-3 flex items-center justify-between bg-[#F8FAFC] dark:bg-white/[0.02]">
                <h2 className="font-display font-semibold text-sm text-[#0F172A] dark:text-white">
                  {dayNames[selectedDayIdx]}
                </h2>
                <span className="text-[11px] font-mono tabular-nums text-[#64748B]">
                  {studentSessions.filter((s) => s.dayIndex === selectedDayIdx).length}
                </span>
              </div>

              {studentSessions.filter((s) => s.dayIndex === selectedDayIdx).length === 0 ? (
                <p className="py-10 text-center text-sm text-[#64748B] dark:text-[#94A3B8]">
                  {t.noSessionsDay}
                </p>
              ) : (
                studentSessions
                  .filter((s) => s.dayIndex === selectedDayIdx)
                  .sort((a, b) => a.startHour - b.startHour)
                  .map((sess) => {
                    const room = rooms.find((r) => r.id === sess.roomId);
                    const cancelled = sess.status === 'cancelled';
                    const changed = sess.status === 'room_changed';
                    return (
                      <button
                        key={sess.id}
                        type="button"
                        onClick={() => onOpenSession(sess)}
                        className="w-full text-start px-4 py-3.5 flex items-center gap-3.5 min-h-[66px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.025] transition-colors"
                      >
                        <div className="w-[50px] shrink-0 font-mono tabular-nums text-end leading-tight">
                          <div className="text-xs font-semibold text-[#0F172A] dark:text-white">
                            {formatFsoHour(sess.startHour)}
                          </div>
                          <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                            {formatFsoHour(sess.endHour)}
                          </div>
                        </div>

                        <div className={`w-[2.5px] h-9 rounded-full shrink-0 ${getRailColor(sess)}`} />

                        <div className="min-w-0 flex-1">
                          <div
                            className={`font-display font-semibold text-sm truncate ${
                              cancelled ? 'line-through text-[#64748B]' : ''
                            }`}
                          >
                            {getModuleLabel(sess, prefs.language)}
                          </div>
                          <div className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5 truncate">
                            {getRoomLabel(room, prefs.language)} · {getSessionTypeLabel(sess.type, t)}
                            {changed ? ` · ${t.roomChangedTag}` : ''}
                            {cancelled ? ` · ${t.cancelledTag}` : ''}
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
            </motion.div>
          </motion.div>
        )}

        {/* MODE 2: WEEKLY ARCHITECTURAL GRID + LIVE CURRENT TIME LINE */}
        {!searchOpen && mode === 'grid' && (
          <motion.div
            key="grid-view"
            initial={{ opacity: 0, y: 6 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -4 }}
            transition={{ duration: 0.16 }}
            className="space-y-2.5"
          >
            <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl overflow-hidden">
              <div ref={gridScrollRef} className="overflow-x-auto">
                <div className="min-w-[740px]">
                  <div className="grid grid-cols-[56px_repeat(6,minmax(0,1fr))] border-b border-black/[0.06] dark:border-white/[0.07] bg-[#F8FAFC] dark:bg-white/[0.02]">
                    <div className="p-2" aria-hidden="true" />
                    {dayShort.map((d, dIdx) => (
                      <div
                        key={d}
                        ref={dIdx === todayIdx ? todayColHeaderRef : undefined}
                        className={`py-2.5 text-center text-xs font-semibold border-s border-black/[0.05] dark:border-white/[0.06] ${
                          dIdx === todayIdx
                            ? 'text-[#1A73E8] dark:text-[#60A5FA]'
                            : 'text-[#475569] dark:text-[#CBD5E1]'
                        }`}
                      >
                        {d}
                      </div>
                    ))}
                  </div>

                  <div className="relative grid grid-cols-[56px_repeat(6,minmax(0,1fr))]">
                    <div className="divide-y divide-black/[0.04] dark:divide-white/[0.05]">
                      {hours.map((h) => (
                        <div
                          key={h}
                          className="h-[52px] pe-2 pt-1.5 text-end text-[10px] font-mono tabular-nums text-[#64748B]"
                        >
                          {String(h).padStart(2, '0')}:00
                        </div>
                      ))}
                    </div>

                    {dayShort.map((_, dayIdx) => {
                      const list = studentSessions.filter((s) => s.dayIndex === dayIdx);
                      const isTodayCol = dayIdx === todayIdx;

                      return (
                        <div
                          key={dayIdx}
                          className="relative border-s border-black/[0.05] dark:border-white/[0.06]"
                          style={{ height: `${hours.length * 52}px` }}
                        >
                          {hours.map((h) => (
                            <div
                              key={h}
                              className="h-[52px] border-b border-black/[0.04] dark:border-white/[0.05]"
                            />
                          ))}

                          {isTodayCol && showNowLine && (
                            <div
                              className="absolute inset-x-0 z-20 pointer-events-none flex items-center"
                              style={{ top: `${nowLineTopPx}px` }}
                            >
                              <div className="w-2 h-2 rounded-full bg-[#DC2626] -ms-1 shrink-0" />
                              <div className="flex-1 h-[1.5px] bg-[#DC2626]" />
                            </div>
                          )}

                          {list.map((sess) => {
                            const top = (sess.startHour - 8) * 52 + 2;
                            const height = Math.max(40, (sess.endHour - sess.startHour) * 52 - 4);
                            const room = rooms.find((r) => r.id === sess.roomId);
                            return (
                              <button
                                key={sess.id}
                                type="button"
                                onClick={() => onOpenSession(sess)}
                                style={{ top: `${top}px`, height: `${height}px` }}
                                className={`absolute inset-x-1 rounded-lg px-2 py-1.5 text-start overflow-hidden transition-opacity hover:opacity-90 ${gridBlockStyle(
                                  sess,
                                )}`}
                              >
                                <div className="text-[10px] font-mono tabular-nums font-semibold truncate">
                                  {formatFsoHour(sess.startHour)} · {getSessionTypeLabel(sess.type, t)}
                                </div>
                                <div
                                  className={`text-[11px] font-semibold leading-tight mt-0.5 line-clamp-2 ${
                                    sess.status === 'cancelled' ? 'line-through' : ''
                                  }`}
                                >
                                  {getModuleLabel(sess, prefs.language)}
                                </div>
                                <div className="text-[10px] opacity-80 truncate mt-0.5">
                                  {getRoomLabel(room, prefs.language)}
                                </div>
                              </button>
                            );
                          })}
                        </div>
                      );
                    })}
                  </div>
                </div>
              </div>
            </div>

            {/* Minimal Typographic Legend */}
            <div className="px-1 flex flex-wrap items-center gap-x-4 gap-y-1.5 text-[11px] text-[#64748B] dark:text-[#94A3B8] no-print">
              <span className="inline-flex items-center gap-1.5">
                <span className="w-2 h-2 rounded-full bg-[#1A73E8]" />
                {t.typeCours}
              </span>
              <span className="inline-flex items-center gap-1.5">
                <span className="w-2 h-2 rounded-full bg-[#0D9488]" />
                {t.typeTD}
              </span>
              <span className="inline-flex items-center gap-1.5">
                <span className="w-2 h-2 rounded-full bg-[#7C3AED]" />
                {t.typeTP}
              </span>
              <span className="inline-flex items-center gap-1.5">
                <span className="w-2 h-2 rounded-full bg-[#D97706]" />
                {t.roomChangedTag}
              </span>
              <span className="inline-flex items-center gap-1.5">
                <span className="w-2 h-2 rounded-full bg-[#DC2626]" />
                {t.cancelledTag}
              </span>
            </div>
          </motion.div>
        )}

        {/* MODE 3: CLEAN MONTH VIEW */}
        {!searchOpen && mode === 'month' && (
          <motion.div
            key="month-view"
            initial={{ opacity: 0, y: 6 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -4 }}
            transition={{ duration: 0.16 }}
            className="grid grid-cols-1 lg:grid-cols-3 gap-4"
          >
            <div className="lg:col-span-2 bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-4">
              <div className="flex items-center justify-between mb-3">
                <h2 className="font-display font-semibold text-sm capitalize">
                  {monthMeta.label}
                </h2>
                <div className="flex items-center gap-1">
                  <button
                    type="button"
                    onClick={() => {
                      const nowDt = new Date();
                      setCalMonth(new Date(nowDt.getFullYear(), nowDt.getMonth(), 1));
                      setSelectedDateNum(nowDt.getDate());
                    }}
                    className="min-h-[32px] px-2.5 rounded-lg bg-[#EEF2F7] dark:bg-white/[0.08] text-[#1A73E8] dark:text-[#60A5FA] text-xs font-semibold me-1"
                  >
                    {t.todayJumpLabel}
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      const prev = new Date(monthMeta.year, monthMeta.month - 1, 1);
                      const maxDays = new Date(prev.getFullYear(), prev.getMonth() + 1, 0).getDate();
                      setCalMonth(prev);
                      setSelectedDateNum((d) => Math.min(d, maxDays));
                    }}
                    className="min-h-[36px] min-w-[36px] flex items-center justify-center rounded-lg hover:bg-black/[0.04] dark:hover:bg-white/[0.05]"
                    aria-label={tr(prefs.language, 'Mois précédent', 'Previous month', 'الشهر السابق')}
                  >
                    <ChevronLeft className="w-4 h-4 rtl:rotate-180" />
                  </button>
                  <button
                    type="button"
                    onClick={() => {
                      const next = new Date(monthMeta.year, monthMeta.month + 1, 1);
                      const maxDays = new Date(next.getFullYear(), next.getMonth() + 1, 0).getDate();
                      setCalMonth(next);
                      setSelectedDateNum((d) => Math.min(d, maxDays));
                    }}
                    className="min-h-[36px] min-w-[36px] flex items-center justify-center rounded-lg hover:bg-black/[0.04] dark:hover:bg-white/[0.05]"
                    aria-label={tr(prefs.language, 'Mois suivant', 'Next month', 'الشهر التالي')}
                  >
                    <ChevronRight className="w-4 h-4 rtl:rotate-180" />
                  </button>
                </div>
              </div>

              <div className="grid grid-cols-7 gap-1 text-center text-[11px] font-medium text-[#64748B] mb-1.5">
                {dayShort.map((d) => (
                  <div key={d}>{d}</div>
                ))}
                <div>{tr(prefs.language, 'Dim', 'Sun', 'أحد')}</div>
              </div>

              <div className="grid grid-cols-7 gap-1">
                {Array.from({ length: monthMeta.leadingBlanks }).map((_, i) => (
                  <div key={`b-${i}`} className="h-11" />
                ))}
                {Array.from({ length: monthMeta.totalDays }, (_, i) => i + 1).map((dayNum) => {
                  const dt = new Date(monthMeta.year, monthMeta.month, dayNum);
                  const jsDay = dt.getDay();
                  const fsoDay = jsDay === 0 ? -1 : jsDay - 1;
                  const count =
                    fsoDay >= 0
                      ? studentSessions.filter((s) => s.dayIndex === fsoDay).length
                      : 0;
                  const selected = selectedDateNum === dayNum;
                  return (
                    <button
                      key={dayNum}
                      type="button"
                      onClick={() => setSelectedDateNum(dayNum)}
                      className={`h-11 rounded-xl flex flex-col items-center justify-center transition-colors ${
                        selected
                          ? 'bg-[#1A73E8] text-white font-semibold'
                          : 'hover:bg-black/[0.04] dark:hover:bg-white/[0.05]'
                      }`}
                    >
                      <span className="font-mono tabular-nums text-xs">{dayNum}</span>
                      {count > 0 && (
                        <div className="flex items-center gap-0.5 mt-0.5">
                          {Array.from({ length: Math.min(3, count) }).map((_, k) => (
                            <span
                              key={k}
                              className={`w-1 h-1 rounded-full ${
                                selected ? 'bg-white' : 'bg-[#1A73E8]'
                              }`}
                            />
                          ))}
                        </div>
                      )}
                    </button>
                  );
                })}
              </div>
            </div>

            <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden self-start">
              <div className="px-4 py-3 bg-[#F8FAFC] dark:bg-white/[0.02]">
                <h3 className="font-display font-semibold text-sm">
                  {selectedDateNum} {monthMeta.label}
                </h3>
              </div>
              {selectedCalDayIdx < 0 ||
              studentSessions.filter((s) => s.dayIndex === selectedCalDayIdx).length === 0 ? (
                <p className="py-8 px-4 text-center text-xs text-[#64748B] dark:text-[#94A3B8]">
                  {t.noSessionsDay}
                </p>
              ) : (
                studentSessions
                  .filter((s) => s.dayIndex === selectedCalDayIdx)
                  .sort((a, b) => a.startHour - b.startHour)
                  .map((sess) => {
                    const room = rooms.find((r) => r.id === sess.roomId);
                    return (
                      <button
                        key={sess.id}
                        type="button"
                        onClick={() => onOpenSession(sess)}
                        className="w-full text-start px-4 py-3 flex items-center gap-3 hover:bg-[#F8FAFC] dark:hover:bg-white/[0.025] transition-colors"
                      >
                        <div className={`w-[2.5px] h-8 rounded-full shrink-0 ${getRailColor(sess)}`} />
                        <div className="min-w-0 flex-1">
                          <div className="text-[11px] font-mono tabular-nums text-[#64748B] dark:text-[#94A3B8]">
                            {formatFsoHour(sess.startHour)}–{formatFsoHour(sess.endHour)} ·{' '}
                            {getSessionTypeLabel(sess.type, t)}
                          </div>
                          <div className="font-display font-semibold text-xs truncate mt-0.5">
                            {getModuleLabel(sess, prefs.language)}
                          </div>
                          <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] truncate">
                            {getRoomLabel(room, prefs.language)}
                          </div>
                        </div>
                      </button>
                    );
                  })
              )}
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
};
