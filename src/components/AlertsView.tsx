import React, { useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import { ArrowUpRight, CheckCheck, ChevronDown } from 'lucide-react';
import { useFso } from '../context/FsoContext';
import { getAlertDetail, getAlertTitle, tr } from '../data/i18n';
import { FsoSession } from '../types/fso';

interface AlertsViewProps {
  onOpenSession?: (session: FsoSession) => void;
}

export const AlertsView: React.FC<AlertsViewProps> = ({ onOpenSession }) => {
  const { alerts, localSessions, prefs, t, markAllAlertsRead } = useFso();
  const [expandedAlertId, setExpandedAlertId] = useState<string | null>(alerts[0]?.id ?? null);
  const lang = prefs.language;

  const getKindLabel = (kind: string) => {
    switch (kind) {
      case 'cancelled':
        return t.cancelledTag;
      case 'room_changed':
        return t.roomChangedTag;
      case 'restored':
        return tr(lang, 'Rétablie', 'Restored', 'مستأنفة');
      default:
        return tr(lang, 'Information', 'Notice', 'إعلان');
    }
  };

  return (
    <div className="space-y-5 max-w-2xl mx-auto">
      {/* Unboxed Editorial Header */}
      <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-3">
        <div>
          <h1 className="font-display font-bold text-[26px] tracking-tight text-[#0F172A] dark:text-white leading-tight">
            {t.alertsTitle}
          </h1>
          <p className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-1">{t.alertsSubtitle}</p>
        </div>

        {alerts.some((a) => !a.read) && (
          <button
            type="button"
            onClick={markAllAlertsRead}
            className="min-h-[36px] px-3 rounded-[10px] bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-medium text-[#334155] dark:text-[#CBD5E1] flex items-center gap-1.5 hover:border-black/[0.18] dark:hover:border-white/[0.18] transition-colors self-start sm:self-auto"
          >
            <CheckCheck className="w-3.5 h-3.5 text-[#1A73E8] dark:text-[#60A5FA]" />
            <span>{t.markAllRead}</span>
          </button>
        )}
      </div>

      {/* Single-Surface Hairline Inbox */}
      <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
        {alerts.length === 0 ? (
          <div className="p-12 text-center text-sm text-[#64748B] dark:text-[#94A3B8]">
            {t.noAlerts}
          </div>
        ) : (
          alerts.map((al) => {
            const expanded = expandedAlertId === al.id;
            const linkedSession = al.sessionId
              ? localSessions.find((s) => s.id === al.sessionId)
              : undefined;

            const kindColor =
              al.kind === 'cancelled'
                ? 'text-[#DC2626] dark:text-[#FCA5A5]'
                : al.kind === 'room_changed'
                ? 'text-[#B45309] dark:text-[#FCD34D]'
                : al.kind === 'restored'
                ? 'text-[#0F766E] dark:text-[#5EEAD4]'
                : 'text-[#1A73E8] dark:text-[#60A5FA]';

            return (
              <div
                key={al.id}
                className={!al.read ? 'bg-[#F8FAFC] dark:bg-white/[0.02]' : ''}
              >
                <button
                  type="button"
                  onClick={() => setExpandedAlertId(expanded ? null : al.id)}
                  className="w-full text-start px-4 py-3.5 flex items-center justify-between gap-3 min-h-[62px] hover:bg-[#F8FAFC] dark:hover:bg-white/[0.025] transition-colors"
                >
                  <div className="flex items-start gap-3 min-w-0">
                    <span
                      className={`mt-1.5 w-2 h-2 rounded-full shrink-0 ${
                        !al.read ? 'bg-[#1A73E8]' : 'bg-transparent'
                      }`}
                    />
                    <div className="min-w-0">
                      <div className="font-display font-semibold text-sm text-[#0F172A] dark:text-white truncate">
                        {getAlertTitle(al, lang)}
                      </div>
                      <div className="flex items-center gap-1.5 text-[11px] mt-0.5">
                        <span className={`font-medium ${kindColor}`}>{getKindLabel(al.kind)}</span>
                        <span className="text-[#94A3B8]" aria-hidden="true">
                          ·
                        </span>
                        <span className="font-mono tabular-nums text-[#64748B] dark:text-[#94A3B8]">
                          {al.timestamp}
                        </span>
                      </div>
                    </div>
                  </div>
                  <ChevronDown
                    className={`w-4 h-4 text-[#94A3B8] shrink-0 transition-transform ${
                      expanded ? 'rotate-180' : ''
                    }`}
                  />
                </button>

                <AnimatePresence initial={false}>
                  {expanded && (
                    <motion.div
                      initial={{ opacity: 0, y: -4 }}
                      animate={{ opacity: 1, y: 0 }}
                      exit={{ opacity: 0, y: -4 }}
                      transition={{ duration: 0.14 }}
                      className="ps-9 pe-4 pb-4 space-y-2.5 text-xs leading-relaxed text-[#475569] dark:text-[#CBD5E1]"
                    >
                      <p>{getAlertDetail(al, lang)}</p>
                      {linkedSession && onOpenSession && (
                        <button
                          type="button"
                          onClick={() => onOpenSession(linkedSession)}
                          className="inline-flex items-center gap-1 text-xs font-semibold text-[#1A73E8] dark:text-[#60A5FA] hover:underline"
                        >
                          <span>{t.openSessionAction}</span>
                          <ArrowUpRight className="w-3.5 h-3.5" />
                        </button>
                      )}
                    </motion.div>
                  )}
                </AnimatePresence>
              </div>
            );
          })
        )}
      </div>
    </div>
  );
};
