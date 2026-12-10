import { AppLanguage, FsoSession } from '../types/fso';

export function formatFsoHour(hour: number): string {
  const h = Math.floor(hour);
  const m = Math.round((hour - h) * 60);
  return `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
}

export function hoursOverlap(aStart: number, aEnd: number, bStart: number, bEnd: number): boolean {
  return aStart < bEnd && bStart < aEnd;
}

// Convert JS Date.getDay() (0=Sun..6=Sat) -> FSO dayIndex (0=Mon..5=Sat, -1=Sun)
export function getTodayDayIndex(now: Date = new Date()): number {
  const d = now.getDay();
  return d === 0 ? -1 : d - 1;
}

export function getCurrentHourFloat(now: Date = new Date()): number {
  return now.getHours() + now.getMinutes() / 60;
}

export function formatCountdown(minutesTotal: number, lang: AppLanguage): string {
  const clamped = Math.max(0, Math.round(minutesTotal));
  const hrs = Math.floor(clamped / 60);
  const mins = clamped % 60;
  if (hrs > 0) {
    return lang === 'ar' ? `${hrs} س ${mins} د` : `${hrs}h ${String(mins).padStart(2, '0')} min`;
  }
  return lang === 'ar' ? `${mins} دقيقة` : `${mins} min`;
}

export function getNextOrCurrentSession(
  sessions: FsoSession[],
  now: Date = new Date(),
): {
  session: FsoSession | null;
  state: 'current' | 'upcoming_today' | 'upcoming_week' | 'none';
  minutesDelta: number;
} {
  const active = sessions.filter((s) => s.status !== 'cancelled');
  if (active.length === 0) return { session: null, state: 'none', minutesDelta: 0 };

  const todayIdx = getTodayDayIndex(now);
  const nowHour = getCurrentHourFloat(now);

  if (todayIdx >= 0) {
    const todaySessions = active
      .filter((s) => s.dayIndex === todayIdx)
      .sort((a, b) => a.startHour - b.startHour);

    const ongoing = todaySessions.find((s) => nowHour >= s.startHour && nowHour < s.endHour);
    if (ongoing) {
      return {
        session: ongoing,
        state: 'current',
        minutesDelta: Math.round((ongoing.endHour - nowHour) * 60),
      };
    }

    const upcomingToday = todaySessions.find((s) => s.startHour > nowHour);
    if (upcomingToday) {
      return {
        session: upcomingToday,
        state: 'upcoming_today',
        minutesDelta: Math.round((upcomingToday.startHour - nowHour) * 60),
      };
    }
  }

  // Otherwise pick the next session in the weekly cycle
  const baseIdx = todayIdx < 0 ? 0 : (todayIdx + 1) % 6;
  for (let offset = 0; offset < 6; offset++) {
    const checkDay = (baseIdx + offset) % 6;
    const dayMatches = active
      .filter((s) => s.dayIndex === checkDay)
      .sort((a, b) => a.startHour - b.startHour);
    if (dayMatches.length > 0) {
      const target = dayMatches[0];
      const daysAhead = todayIdx < 0 ? checkDay + 1 : offset + 1;
      const minsAhead = Math.round((daysAhead * 24 - nowHour + target.startHour) * 60);
      return { session: target, state: 'upcoming_week', minutesDelta: minsAhead };
    }
  }

  return { session: null, state: 'none', minutesDelta: 0 };
}

export function getNextFourWeeksReminders(
  session: FsoSession,
  reminderMinutes: number,
  lang: AppLanguage,
): string[] {
  const dates: string[] = [];
  const today = new Date();
  const currentJsDay = today.getDay(); // 0..6
  const targetJsDay = session.dayIndex + 1; // 1=Mon..6=Sat

  let deltaDays = targetJsDay - currentJsDay;
  if (deltaDays < 0) deltaDays += 7;

  const locale = lang === 'ar' ? 'ar-MA' : lang === 'en' ? 'en-US' : 'fr-FR';

  for (let week = 0; week < 4; week++) {
    const dt = new Date(today);
    dt.setDate(today.getDate() + deltaDays + week * 7);
    const totalMinutes = Math.round(session.startHour * 60) - reminderMinutes;
    const remH = Math.floor(totalMinutes / 60);
    const remM = totalMinutes % 60;
    const dateStr = dt.toLocaleDateString(locale, {
      weekday: 'short',
      day: '2-digit',
      month: 'short',
    });
    dates.push(`${dateStr} · ${String(remH).padStart(2, '0')}:${String(remM).padStart(2, '0')}`);
  }
  return dates;
}
