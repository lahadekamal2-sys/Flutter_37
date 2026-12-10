import React, { useMemo, useState } from 'react';
import { motion } from 'motion/react';
import { ChevronRight, Search } from 'lucide-react';
import { useFso } from '../context/FsoContext';
import {
  DAYS_I18N,
  getModuleLabel,
  getRoomLabel,
  getSessionTypeLabel,
} from '../data/i18n';
import { FsoSession, FsoSessionType } from '../types/fso';
import { formatFsoHour } from '../utils/fsoTime';

interface SearchViewProps {
  onOpenSession: (session: FsoSession) => void;
  query: string;
  onQueryChange: (q: string) => void;
}

export const SearchView: React.FC<SearchViewProps> = ({
  onOpenSession,
  query,
  onQueryChange,
}) => {
  const { studentSessions, rooms, prefs, t } = useFso();
  const [typeFilter, setTypeFilter] = useState<'ALL' | FsoSessionType>('ALL');
  const dayNames = DAYS_I18N[prefs.language];

  const filterTabs: { id: 'ALL' | FsoSessionType; label: string }[] = [
    { id: 'ALL', label: t.filterAll },
    { id: 'Cours', label: t.typeCours },
    { id: 'TD', label: t.typeTD },
    { id: 'TP', label: t.typeTP },
  ];

  const results = useMemo(() => {
    const q = query.trim().toLowerCase();
    return studentSessions.filter((sess) => {
      if (typeFilter !== 'ALL' && sess.type !== typeFilter) return false;
      if (!q) return true;
      const room = rooms.find((r) => r.id === sess.roomId);
      const haystack = [
        sess.moduleFr,
        sess.moduleEn ?? '',
        sess.moduleAr,
        sess.moduleCode,
        sess.teacher,
        room?.name ?? '',
        room?.nameEn ?? '',
        room?.nameAr ?? '',
        room?.building ?? '',
        room?.buildingEn ?? '',
        room?.buildingAr ?? '',
      ]
        .join(' ')
        .toLowerCase();
      return haystack.includes(q);
    });
  }, [studentSessions, rooms, query, typeFilter]);

  return (
    <div className="space-y-3">
      <div className="flex flex-col sm:flex-row sm:items-center gap-2.5">
        <div className="relative flex-1">
          <Search className="w-4 h-4 text-[#64748B] absolute top-1/2 -translate-y-1/2 start-3.5" />
          <input
            type="search"
            value={query}
            onChange={(e) => onQueryChange(e.target.value)}
            placeholder={t.searchPlaceholder}
            className="w-full min-h-[42px] ps-10 pe-4 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-sm focus:outline-none focus:border-[#1A73E8]"
          />
        </div>

        <div className="grid grid-cols-4 sm:inline-flex items-center p-0.5 rounded-[10px] bg-[#E8ECF2] dark:bg-[#161B26] border border-black/[0.04] dark:border-white/[0.05]">
          {filterTabs.map((tab) => {
            const active = typeFilter === tab.id;
            return (
              <button
                key={tab.id}
                type="button"
                onClick={() => setTypeFilter(tab.id)}
                className={`relative min-h-[34px] px-3 rounded-[8px] text-xs transition-colors whitespace-nowrap ${
                  active
                    ? 'text-[#0F172A] dark:text-white font-semibold'
                    : 'text-[#64748B] dark:text-[#94A3B8] font-medium'
                }`}
              >
                {active && (
                  <motion.div
                    layoutId="searchFilterPill"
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

      {/* Single-Surface Results List */}
      <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
        {results.length === 0 ? (
          <div className="p-10 text-center text-sm text-[#64748B] dark:text-[#94A3B8]">
            {t.searchEmpty}
          </div>
        ) : (
          results.map((sess) => {
            const room = rooms.find((r) => r.id === sess.roomId);
            return (
              <button
                key={sess.id}
                type="button"
                onClick={() => onOpenSession(sess)}
                className="w-full text-start px-4 py-3.5 hover:bg-[#F8FAFC] dark:hover:bg-white/[0.025] transition-colors flex items-center justify-between gap-3 min-h-[64px]"
              >
                <div className="min-w-0">
                  <div className="text-xs font-mono tabular-nums text-[#1A73E8] dark:text-[#60A5FA] font-semibold">
                    {dayNames[sess.dayIndex]} · {formatFsoHour(sess.startHour)}–
                    {formatFsoHour(sess.endHour)} · {getSessionTypeLabel(sess.type, t)}
                  </div>
                  <div className="font-display font-semibold text-sm mt-0.5 truncate">
                    {getModuleLabel(sess, prefs.language)}
                  </div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5 truncate">
                    {getRoomLabel(room, prefs.language)} · {sess.teacher}
                  </div>
                </div>
                <ChevronRight className="w-4 h-4 text-[#94A3B8] shrink-0 rtl:rotate-180" />
              </button>
            );
          })
        )}
      </div>
    </div>
  );
};
