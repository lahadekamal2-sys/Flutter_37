import React, { useState } from 'react';
import { AnimatePresence, motion, PanInfo } from 'motion/react';
import { Bell, CalendarCheck, ChevronDown, MapPin, Navigation, User, X } from 'lucide-react';
import { useFso } from '../context/FsoContext';
import {
  DAYS_I18N,
  getModuleLabel,
  getRoomBuildingLabel,
  getRoomLabel,
  getSessionTypeLabel,
  tr,
} from '../data/i18n';
import { FsoSession } from '../types/fso';
import { formatFsoHour, getNextFourWeeksReminders } from '../utils/fsoTime';

interface SessionDetailSheetProps {
  session: FsoSession;
  onClose: () => void;
  onFilterByTeacher?: (teacher: string) => void;
}

export const SessionDetailSheet: React.FC<SessionDetailSheetProps> = ({
  session,
  onClose,
  onFilterByTeacher,
}) => {
  const { localSessions, rooms, prefs, t, toggleSessionReminder } = useFso();
  const [imgErr, setImgErr] = useState(false);
  const [showMap, setShowMap] = useState(false);
  const [showDates, setShowDates] = useState(false);

  const liveSession = localSessions.find((s) => s.id === session.id) ?? session;
  const room = rooms.find((r) => r.id === liveSession.roomId);
  const prevRoom = liveSession.previousRoomId
    ? rooms.find((r) => r.id === liveSession.previousRoomId)
    : undefined;
  const dayNames = DAYS_I18N[prefs.language];

  const reminderDates = getNextFourWeeksReminders(
    liveSession,
    prefs.reminderMinutes,
    prefs.language,
  );

  const origin = { x: 14, y: 56 };
  const isAr = prefs.language === 'ar';

  const handleDragEnd = (_event: MouseEvent | TouchEvent | PointerEvent, info: PanInfo) => {
    if (info.offset.y > 90 || info.velocity.y > 500) {
      onClose();
    }
  };

  return (
    <motion.div
      initial={{ opacity: 0 }}
      animate={{ opacity: 1 }}
      exit={{ opacity: 0 }}
      transition={{ duration: 0.18 }}
      className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-end lg:items-center justify-center"
      onClick={onClose}
    >
      <motion.div
        initial={{ opacity: 0, y: 36, scale: 0.985 }}
        animate={{ opacity: 1, y: 0, scale: 1 }}
        exit={{ opacity: 0, y: 36, scale: 0.985 }}
        transition={{ duration: 0.22, ease: [0.16, 1, 0.3, 1] }}
        drag="y"
        dragConstraints={{ top: 0, bottom: 260 }}
        dragElastic={{ top: 0, bottom: 0.35 }}
        onDragEnd={handleDragEnd}
        className="w-full max-w-lg bg-white dark:bg-[#11151D] rounded-t-2xl lg:rounded-2xl overflow-hidden shadow-2xl max-h-[90vh] flex flex-col border border-black/[0.08] dark:border-white/[0.08]"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Seamless Blended Room Photo Header */}
        <div className="relative h-48 sm:h-52 bg-white dark:bg-[#11151D] shrink-0 overflow-hidden">
          <div className="lg:hidden absolute top-2 left-1/2 -translate-x-1/2 z-20 w-9 h-1 rounded-full bg-black/25 dark:bg-white/55" />

          {room && !imgErr ? (
            <img
              src={room.imageUrl}
              alt={getRoomLabel(room, prefs.language)}
              referrerPolicy="no-referrer"
              onError={() => setImgErr(true)}
              style={{
                WebkitMaskImage:
                  'linear-gradient(to bottom, rgba(0,0,0,1) 0%, rgba(0,0,0,0.82) 60%, transparent 100%)',
                maskImage:
                  'linear-gradient(to bottom, rgba(0,0,0,1) 0%, rgba(0,0,0,0.82) 60%, transparent 100%)',
              }}
              className="w-full h-full object-cover saturate-[1.16] contrast-[1.05]"
            />
          ) : null}
          <div className="absolute inset-0 bg-gradient-to-t from-white via-white/70 via-36% to-transparent dark:from-[#11151D] dark:via-[#11151D]/76" />

          <button
            type="button"
            onClick={onClose}
            className="absolute top-3 end-3 z-20 min-h-[36px] min-w-[36px] rounded-full bg-white/75 dark:bg-[#11151D]/75 backdrop-blur-md text-[#0F172A] dark:text-white border border-black/[0.07] dark:border-white/[0.1] flex items-center justify-center hover:bg-white dark:hover:bg-[#11151D] transition-colors"
            aria-label={t.closeLabel}
          >
            <X className="w-4 h-4" />
          </button>

          <div className="absolute z-10 bottom-3.5 inset-x-4">
            <div className="text-[11px] font-mono tabular-nums text-[#475569] dark:text-[#94A3B8]">
              {liveSession.moduleCode} · {getSessionTypeLabel(liveSession.type, t)} ·{' '}
              {dayNames[liveSession.dayIndex]} {formatFsoHour(liveSession.startHour)}–
              {formatFsoHour(liveSession.endHour)}
            </div>
            <h2 className="font-display font-bold text-lg leading-snug mt-0.5 text-[#0F172A] dark:text-white">
              {getModuleLabel(liveSession, prefs.language)}
            </h2>
          </div>
        </div>

        {/* Hairline-Divided Details Body */}
        <div className="overflow-y-auto divide-y divide-black/[0.06] dark:divide-white/[0.07]">
          {liveSession.status === 'room_changed' && prevRoom && (
            <div className="px-4 py-3 bg-[#FFFBEB] dark:bg-[#451A03]/45 text-xs text-[#92400E] dark:text-[#FCD34D]">
              <strong>{t.roomChangedTag}</strong> · {t.previousRoom} :{' '}
              {getRoomLabel(prevRoom, prefs.language)}
            </div>
          )}

          {liveSession.status === 'cancelled' && (
            <div className="px-4 py-3 bg-[#FEF2F2] dark:bg-[#450A0A]/50 text-xs text-[#991B1B] dark:text-[#FCA5A5] font-semibold">
              {t.cancelledTag}
            </div>
          )}

          {/* Location + Mini-Map */}
          <div className="px-4 py-3.5 space-y-3 text-sm">
            <div className="flex items-start gap-3">
              <MapPin className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] mt-0.5 shrink-0" />
              <div className="flex-1 min-w-0">
                <div className="font-semibold text-[#0F172A] dark:text-white">
                  {getRoomLabel(room, prefs.language)}
                </div>
                <div className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                  {getRoomBuildingLabel(room, prefs.language)} · {room?.capacity} {t.placesLabel}
                </div>
              </div>
              {room && (
                <button
                  type="button"
                  onClick={() => setShowMap((v) => !v)}
                  className="min-h-[34px] px-2.5 rounded-[10px] bg-[#EEF2F7] dark:bg-white/[0.08] text-[#1A73E8] dark:text-[#60A5FA] text-xs font-semibold flex items-center gap-1 shrink-0"
                >
                  <Navigation className="w-3.5 h-3.5" />
                  <span>{t.mapLabel}</span>
                </button>
              )}
            </div>

            <AnimatePresence initial={false}>
              {showMap && room && (
                <motion.div
                  initial={{ opacity: 0, y: -4 }}
                  animate={{ opacity: 1, y: 0 }}
                  exit={{ opacity: 0, y: -4 }}
                  transition={{ duration: 0.18 }}
                  className="rounded-xl overflow-hidden border border-black/[0.06] dark:border-white/[0.08] bg-[#F5F6F8] dark:bg-[#090B0F] p-2"
                >
                  <svg viewBox="0 0 100 68" className="w-full h-36 rounded-lg bg-white dark:bg-[#11151D]">
                    <path
                      d="M 14 56 L 34 40 L 62 40 L 80 34"
                      fill="none"
                      stroke="#CBD5E1"
                      strokeWidth="2.2"
                      strokeLinecap="round"
                    />
                    <rect x="20" y="22" width="16" height="16" rx="2" fill="#FFFFFF" stroke="#94A3B8" strokeWidth="0.5" />
                    <text x="28" y="20" fontSize="2.8" textAnchor="middle" fill="#64748B">
                      {tr(prefs.language, 'Amphis', 'Halls', 'المدرجات')}
                    </text>

                    <rect x="43" y="34" width="12" height="12" rx="2" fill="#FFFFFF" stroke="#94A3B8" strokeWidth="0.5" />
                    <text x="49" y="32" fontSize="2.8" textAnchor="middle" fill="#64748B">
                      {tr(prefs.language, 'Central', 'Central', 'المركزي')}
                    </text>

                    <rect x="56" y="22" width="14" height="12" rx="2" fill="#FFFFFF" stroke="#94A3B8" strokeWidth="0.5" />
                    <text x="63" y="20" fontSize="2.8" textAnchor="middle" fill="#64748B">
                      {tr(prefs.language, 'Bloc B', 'Block B', 'الجناح ب')}
                    </text>

                    <rect x="60" y="50" width="14" height="12" rx="2" fill="#FFFFFF" stroke="#94A3B8" strokeWidth="0.5" />
                    <text x="67" y="48" fontSize="2.8" textAnchor="middle" fill="#64748B">
                      {tr(prefs.language, 'Bloc C', 'Block C', 'الجناح ج')}
                    </text>

                    <rect x="74" y="28" width="14" height="14" rx="2" fill="#FFFFFF" stroke="#94A3B8" strokeWidth="0.5" />
                    <text x="81" y="26" fontSize="2.8" textAnchor="middle" fill="#64748B">
                      {tr(prefs.language, 'Info', 'IT Lab', 'المعلوميات')}
                    </text>

                    <path
                      d={`M ${origin.x} ${origin.y} Q ${(origin.x + room.mapX) / 2} ${
                        Math.min(origin.y, room.mapY) - 4
                      } ${room.mapX} ${room.mapY * 0.85}`}
                      fill="none"
                      stroke="#1A73E8"
                      strokeWidth="1.3"
                      strokeDasharray="2.2 1.5"
                    />

                    <circle cx={origin.x} cy={origin.y} r="2.2" fill="#16A34A" stroke="#FFF" strokeWidth="0.6" />
                    <text x={origin.x} y={origin.y + 5.5} fontSize="2.6" textAnchor="middle" fill="#16A34A" fontWeight="700">
                      {tr(prefs.language, 'Entrée', 'Entrance', 'المدخل')}
                    </text>

                    <circle cx={room.mapX} cy={room.mapY * 0.85} r="3" fill="#1A73E8" stroke="#FFF" strokeWidth="0.7" />
                    <text
                      x={room.mapX}
                      y={room.mapY * 0.85 - 4.5}
                      fontSize="2.8"
                      textAnchor="middle"
                      fill="#1A73E8"
                      fontWeight="700"
                    >
                      {getRoomLabel(room, prefs.language).split(' ').slice(0, 2).join(' ')}
                    </text>
                  </svg>
                </motion.div>
              )}
            </AnimatePresence>
          </div>

          {/* Teacher */}
          <div className="px-4 py-3.5 flex items-center gap-3 text-sm">
            <User className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0" />
            <div className="flex-1 min-w-0">
              <div className="font-semibold text-[#0F172A] dark:text-white truncate">
                {liveSession.teacher}
              </div>
              <div className="text-xs font-mono tabular-nums text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                {liveSession.filiere} · {liveSession.semestre} · {liveSession.groupe}
              </div>
            </div>
            {onFilterByTeacher && (
              <button
                type="button"
                onClick={() => {
                  onFilterByTeacher(liveSession.teacher);
                  onClose();
                }}
                className="min-h-[34px] px-2.5 rounded-[10px] bg-[#EEF2F7] dark:bg-white/[0.08] text-[#0F172A] dark:text-white text-xs font-semibold shrink-0"
              >
                {t.teacherSearchHint}
              </button>
            )}
          </div>

          {/* Reminder Switch */}
          <div className="px-4 py-3.5 space-y-2.5">
            <div className="flex items-center justify-between gap-3">
              <div className="flex items-center gap-3">
                <Bell className="w-4 h-4 text-[#64748B] dark:text-[#94A3B8] shrink-0" />
                <div>
                  <div className="font-medium text-sm text-[#0F172A] dark:text-white">
                    {t.remindMe}
                  </div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                    {prefs.reminderMinutes} {t.remindBeforeSuffix}
                  </div>
                </div>
              </div>

              <button
                type="button"
                role="switch"
                aria-checked={liveSession.reminderEnabled}
                onClick={() => toggleSessionReminder(liveSession.id)}
                className={`relative w-11 h-6 rounded-full transition-colors shrink-0 ${
                  liveSession.reminderEnabled
                    ? 'bg-[#1A73E8]'
                    : 'bg-[#CBD5E1] dark:bg-[#334155]'
                }`}
              >
                <span
                  className={`block w-5 h-5 rounded-full bg-white shadow-xs transition-transform ${
                    liveSession.reminderEnabled
                      ? isAr
                        ? '-translate-x-5.5'
                        : 'translate-x-5.5'
                      : isAr
                      ? '-translate-x-0.5'
                      : 'translate-x-0.5'
                  }`}
                />
              </button>
            </div>

            {liveSession.reminderEnabled && liveSession.status !== 'cancelled' && (
              <div className="ps-7">
                <button
                  type="button"
                  onClick={() => setShowDates((v) => !v)}
                  className="text-xs font-medium text-[#1A73E8] dark:text-[#60A5FA] flex items-center gap-1"
                >
                  <span>
                    {tr(
                      prefs.language,
                      'Voir les 4 rappels programmés',
                      'View 4 scheduled reminders',
                      'عرض مواعيد التذكير الأربعة',
                    )}
                  </span>
                  <ChevronDown
                    className={`w-3.5 h-3.5 transition-transform ${showDates ? 'rotate-180' : ''}`}
                  />
                </button>

                <AnimatePresence initial={false}>
                  {showDates && (
                    <motion.div
                      initial={{ opacity: 0, y: -4 }}
                      animate={{ opacity: 1, y: 0 }}
                      exit={{ opacity: 0, y: -4 }}
                      transition={{ duration: 0.14 }}
                      className="pt-2.5 grid grid-cols-2 gap-1.5 text-[11px] font-mono tabular-nums text-[#475569] dark:text-[#94A3B8]"
                    >
                      {reminderDates.map((d) => (
                        <div key={d} className="flex items-center gap-1">
                          <CalendarCheck className="w-3 h-3 text-[#16A34A] shrink-0" />
                          <span className="truncate">{d}</span>
                        </div>
                      ))}
                    </motion.div>
                  )}
                </AnimatePresence>
              </div>
            )}
          </div>
        </div>
      </motion.div>
    </motion.div>
  );
};
