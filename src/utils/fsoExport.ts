import {
  UI_TEXT,
  getModuleLabel,
  getRoomBuildingLabel,
  getRoomLabel,
  getSessionTypeLabel,
} from '../data/i18n';
import { AppLanguage, FsoRoom, FsoSession } from '../types/fso';
import { formatFsoHour } from './fsoTime';

function getCurrentWeekMonday(): Date {
  const now = new Date();
  const jsDay = now.getDay(); // 0=Sun..6=Sat
  const diffToMonday = jsDay === 0 ? -6 : 1 - jsDay;
  const monday = new Date(now);
  monday.setHours(0, 0, 0, 0);
  monday.setDate(now.getDate() + diffToMonday);
  return monday;
}

function toIcsDate(baseMonday: Date, dayIndex: number, hourFloat: number): string {
  const dt = new Date(baseMonday);
  dt.setDate(baseMonday.getDate() + dayIndex);
  const h = Math.floor(hourFloat);
  const m = Math.round((hourFloat - h) * 60);
  const y = dt.getFullYear();
  const mo = String(dt.getMonth() + 1).padStart(2, '0');
  const d = String(dt.getDate()).padStart(2, '0');
  return `${y}${mo}${d}T${String(h).padStart(2, '0')}${String(m).padStart(2, '0')}00`;
}

export function downloadFsoICal(
  sessions: FsoSession[],
  rooms: FsoRoom[],
  language: AppLanguage = 'fr',
): void {
  const baseMonday = getCurrentWeekMonday();
  const t = UI_TEXT[language];
  const prodLang = language.toUpperCase();
  const lines = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    `PRODID:-//FSO Oujda//${t.navWeek}//${prodLang}`,
    'CALSCALE:GREGORIAN',
  ];

  sessions
    .filter((s) => s.status !== 'cancelled')
    .forEach((s) => {
      const room = rooms.find((r) => r.id === s.roomId);
      const typeLabel = getSessionTypeLabel(s.type, t);
      const moduleLabel = getModuleLabel(s, language);
      const locationLabel = room
        ? `${getRoomLabel(room, language)} - ${getRoomBuildingLabel(room, language)}`
        : 'FSO Oujda';

      lines.push('BEGIN:VEVENT');
      lines.push(`UID:${s.id}@fso.ump.ma`);
      lines.push(`SUMMARY:[${typeLabel}] ${moduleLabel}`);
      lines.push(`LOCATION:${locationLabel}`);
      lines.push(
        `DESCRIPTION:${s.moduleCode} · ${s.teacher} · ${formatFsoHour(s.startHour)}-${formatFsoHour(
          s.endHour,
        )}`,
      );
      lines.push(`DTSTART:${toIcsDate(baseMonday, s.dayIndex, s.startHour)}`);
      lines.push(`DTEND:${toIcsDate(baseMonday, s.dayIndex, s.endHour)}`);
      lines.push('RRULE:FREQ=WEEKLY;COUNT=12');
      lines.push('END:VEVENT');
    });

  lines.push('END:VCALENDAR');
  const blob = new Blob([lines.join('\r\n')], { type: 'text/calendar;charset=utf-8' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download =
    language === 'en'
      ? 'fso-oujda-timetable.ics'
      : language === 'ar'
      ? 'fso-oujda-schedule-ar.ics'
      : 'emploi-du-temps-fso-oujda.ics';
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
}
