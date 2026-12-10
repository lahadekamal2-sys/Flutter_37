import React, { useMemo, useRef } from 'react';
import { Building2, Edit3 } from 'lucide-react';
import { useFso } from '../context/FsoContext';
import {
  getFiliereDeptLabel,
  getFiliereLabel,
  getModuleLabel,
  getSessionTypeLabel,
  tr,
} from '../data/i18n';
import { FsoSessionType } from '../types/fso';
import { FsoCrestMark } from './FsoCrestMark';

interface ProfileViewProps {
  onOpenAdmin: () => void;
}

export const ProfileView: React.FC<ProfileViewProps> = ({ onOpenAdmin }) => {
  const { prefs, filieres, studentSessions, t, reopenOnboarding } = useFso();
  const tapCountRef = useRef(0);
  const tapTimerRef = useRef<number | null>(null);
  const holdTimerRef = useRef<number | null>(null);

  const lang = prefs.language;
  const filiereInfo = filieres.find((f) => f.code === prefs.filiere);

  const summary = useMemo(() => {
    const active = studentSessions.filter((s) => s.status !== 'cancelled');
    const weeklyHours = active.reduce((acc, s) => acc + (s.endHour - s.startHour), 0);
    const remindersCount = active.filter((s) => s.reminderEnabled).length;

    const moduleMap = new Map<
      string,
      {
        code: string;
        moduleFr: string;
        moduleEn?: string;
        moduleAr: string;
        teacher: string;
        types: Set<FsoSessionType>;
      }
    >();
    active.forEach((s) => {
      const existing = moduleMap.get(s.moduleCode);
      if (existing) {
        existing.types.add(s.type);
      } else {
        moduleMap.set(s.moduleCode, {
          code: s.moduleCode,
          moduleFr: s.moduleFr,
          moduleEn: s.moduleEn,
          moduleAr: s.moduleAr,
          teacher: s.teacher,
          types: new Set([s.type]),
        });
      }
    });

    return {
      weeklyHours,
      remindersCount,
      modules: Array.from(moduleMap.values()),
    };
  }, [studentSessions]);

  // Discreet 5-tap or 700ms long-press trigger for Administration access (zero visible clues)
  const handleSecretTap = () => {
    tapCountRef.current += 1;
    if (tapTimerRef.current) window.clearTimeout(tapTimerRef.current);
    if (tapCountRef.current >= 5) {
      tapCountRef.current = 0;
      onOpenAdmin();
      return;
    }
    tapTimerRef.current = window.setTimeout(() => {
      tapCountRef.current = 0;
    }, 2400);
  };

  const startSecretHold = () => {
    if (holdTimerRef.current) window.clearTimeout(holdTimerRef.current);
    holdTimerRef.current = window.setTimeout(() => {
      tapCountRef.current = 0;
      onOpenAdmin();
    }, 700);
  };

  const cancelSecretHold = () => {
    if (holdTimerRef.current) {
      window.clearTimeout(holdTimerRef.current);
      holdTimerRef.current = null;
    }
  };

  return (
    <div className="space-y-5 max-w-2xl mx-auto">
      {/* Unboxed Editorial Header */}
      <div className="flex items-center justify-between gap-3">
        <div>
          <h1 className="font-display font-bold text-[26px] tracking-tight text-[#0F172A] dark:text-white leading-tight">
            {t.profileTitle}
          </h1>
          <p className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-1 font-mono tabular-nums">
            {prefs.filiere} · {prefs.semestre} · {prefs.groupe}
          </p>
        </div>

        <button
          type="button"
          onClick={reopenOnboarding}
          className="min-h-[36px] px-3 rounded-[10px] bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-medium text-[#0F172A] dark:text-white flex items-center gap-1.5 hover:border-black/[0.18] dark:hover:border-white/[0.18] transition-colors shrink-0"
        >
          <Edit3 className="w-3.5 h-3.5 text-[#1A73E8] dark:text-[#60A5FA]" />
          <span>{tr(prefs.language, 'Modifier', 'Edit', 'تعديل')}</span>
        </button>
      </div>

      {/* Unified Academic Identity & Ledger Card (No Nested Boxes) */}
      <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
        <div className="p-4 sm:p-5 flex items-center gap-3.5">
          <div
            onPointerDown={startSecretHold}
            onPointerUp={cancelSecretHold}
            onPointerLeave={cancelSecretHold}
            onPointerCancel={cancelSecretHold}
            style={{ touchAction: 'manipulation', WebkitTapHighlightColor: 'transparent' }}
            className="select-none cursor-default"
          >
            <FsoCrestMark size="lg" />
          </div>
          <div className="min-w-0 flex-1">
            <div className="font-display font-semibold text-sm sm:text-base text-[#0F172A] dark:text-white truncate">
              {filiereInfo ? getFiliereLabel(filiereInfo, lang) : prefs.filiere}
            </div>
            {filiereInfo && (
              <div className="text-xs text-[#64748B] dark:text-[#94A3B8] flex items-center gap-1.5 mt-0.5 truncate">
                <Building2 className="w-3.5 h-3.5 shrink-0" />
                <span className="truncate">{getFiliereDeptLabel(filiereInfo, lang)}</span>
              </div>
            )}
          </div>
        </div>

        {/* Academic Tuple Row */}
        <div className="grid grid-cols-3 divide-x divide-black/[0.05] dark:divide-white/[0.06]">
          <div className="px-4 py-3">
            <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8]">{t.stepFiliere}</div>
            <div className="font-display font-bold text-sm mt-0.5 text-[#0F172A] dark:text-white">
              {prefs.filiere}
            </div>
          </div>
          <div className="px-4 py-3">
            <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8]">{t.stepSemestre}</div>
            <div className="font-mono font-bold text-sm mt-0.5 text-[#0F172A] dark:text-white tabular-nums">
              {prefs.semestre}
            </div>
          </div>
          <div className="px-4 py-3">
            <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8]">{t.stepGroupe}</div>
            <div className="font-mono font-bold text-sm mt-0.5 text-[#0F172A] dark:text-white tabular-nums">
              {prefs.groupe}
            </div>
          </div>
        </div>

        {/* Weekly Ledger Row */}
        <div className="grid grid-cols-3 divide-x divide-black/[0.05] dark:divide-white/[0.06] bg-[#F8FAFC] dark:bg-white/[0.02]">
          <div className="px-4 py-3">
            <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] truncate">
              {t.profileWeeklyHours}
            </div>
            <div className="font-mono font-semibold text-base tabular-nums mt-0.5 text-[#0F172A] dark:text-white">
              {summary.weeklyHours}h
            </div>
          </div>
          <div className="px-4 py-3">
            <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] truncate">
              {tr(lang, 'Modules', 'Modules', 'الوحدات')}
            </div>
            <div className="font-mono font-semibold text-base tabular-nums mt-0.5 text-[#0F172A] dark:text-white">
              {summary.modules.length}
            </div>
          </div>
          <div className="px-4 py-3">
            <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] truncate">
              {t.profileRemindersActive}
            </div>
            <div className="font-mono font-semibold text-base tabular-nums mt-0.5 text-[#0F172A] dark:text-white">
              {summary.remindersCount}
            </div>
          </div>
        </div>
      </div>

      {/* Enrolled Modules List */}
      <div className="space-y-2.5">
        <div className="flex items-baseline justify-between px-0.5">
          <h2 className="font-display font-semibold text-base tracking-tight text-[#0F172A] dark:text-white">
            {t.profileModulesTitle}
          </h2>
          <span className="text-xs font-mono tabular-nums text-[#64748B] dark:text-[#94A3B8]">
            {summary.modules.length}
          </span>
        </div>

        <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
          {summary.modules.map((mod) => (
            <div key={mod.code} className="px-4 py-3 flex items-center justify-between gap-3">
              <div className="min-w-0">
                <div className="font-display font-semibold text-sm text-[#0F172A] dark:text-white truncate">
                  {getModuleLabel(mod, lang)}
                </div>
                <div className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5 truncate">
                  {mod.teacher}
                </div>
              </div>
              <div className="text-end shrink-0">
                <div className="text-[11px] font-mono text-[#1A73E8] dark:text-[#60A5FA] font-semibold">
                  {mod.code}
                </div>
                <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                  {Array.from(mod.types)
                    .map((tp) => getSessionTypeLabel(tp, t))
                    .join(' · ')}
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Institutional Footer */}
      <div className="pt-1 pb-1 text-center select-none">
        <button
          type="button"
          onClick={handleSecretTap}
          onPointerDown={startSecretHold}
          onPointerUp={cancelSecretHold}
          onPointerLeave={cancelSecretHold}
          onPointerCancel={cancelSecretHold}
          style={{ touchAction: 'manipulation', WebkitTapHighlightColor: 'transparent' }}
          className="text-[11px] text-[#94A3B8] dark:text-[#64748B] tracking-wide py-2 px-4 cursor-default"
        >
          FSO Oujda
        </button>
      </div>
    </div>
  );
};
