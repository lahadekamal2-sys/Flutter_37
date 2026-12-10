import React, { createContext, useContext, useEffect, useMemo, useRef, useState } from 'react';
import {
  buildFallbackSessionsForSelection,
  FSO_AMPHI_IMAGE,
  FSO_FILIERES,
  FSO_GROUPES,
  FSO_LAB_IMAGE,
  FSO_LIBRARY_IMAGE,
  FSO_ROOMS,
  FSO_SEMESTRES,
  INITIAL_FSO_ALERTS,
  INITIAL_FSO_SESSIONS,
  lookupEnglishModuleName,
} from '../data/fsoSeed';
import { DAYS_I18N, getModuleLabel, getRoomLabel, tr, UI_TEXT } from '../data/i18n';
import {
  AdminAuditEntry,
  AppLanguage,
  FiliereCode,
  FiliereInfo,
  FsoAlert,
  FsoRoom,
  FsoSession,
  GroupeCode,
  SemestreCode,
  StudentPrefs,
} from '../types/fso';
import { formatFsoHour, getCurrentHourFloat, getTodayDayIndex, hoursOverlap } from '../utils/fsoTime';

const STORAGE_KEY = 'fso_oujda_app_v3';
export const ADMIN_ACCESS_CODE = 'FSO2026';

interface PersistedFsoState {
  prefs: StudentPrefs;
  lastSyncAt: string;
  filieres: FiliereInfo[];
  semestres: SemestreCode[];
  groupes: GroupeCode[];
  rooms: FsoRoom[];
  serverSessions: FsoSession[];
  localSessions: FsoSession[];
  alerts: FsoAlert[];
  auditLogs: AdminAuditEntry[];
  adminUnlocked: boolean;
  adminAccessCode: string;
}

function nowStamp(): string {
  const d = new Date();
  const dd = String(d.getDate()).padStart(2, '0');
  const mm = String(d.getMonth() + 1).padStart(2, '0');
  const hh = String(d.getHours()).padStart(2, '0');
  const min = String(d.getMinutes()).padStart(2, '0');
  return `${dd}/${mm} · ${hh}:${min}`;
}

function resolveCurrentRoomImage(room: FsoRoom): string {
  const seedMatch = FSO_ROOMS.find((r) => r.id === room.id);
  if (seedMatch) return seedMatch.imageUrl;
  if (room.category === 'amphi') return FSO_AMPHI_IMAGE;
  if (room.category === 'labo') return FSO_LAB_IMAGE;
  return FSO_LIBRARY_IMAGE;
}

function enrichSessionEn(sess: FsoSession): FsoSession {
  if (sess.moduleEn) return sess;
  return {
    ...sess,
    moduleEn: lookupEnglishModuleName(sess.moduleCode, sess.moduleFr) || sess.moduleFr,
  };
}

function loadState(): PersistedFsoState {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw) as Partial<PersistedFsoState>;
      const filieres =
        Array.isArray(parsed.filieres) && parsed.filieres.length > 0
          ? parsed.filieres
          : FSO_FILIERES;
      const semestres =
        Array.isArray(parsed.semestres) && parsed.semestres.length > 0
          ? parsed.semestres
          : FSO_SEMESTRES;
      const groupes =
        Array.isArray(parsed.groupes) && parsed.groupes.length > 0
          ? parsed.groupes
          : FSO_GROUPES;
      return {
        prefs: {
          hasCompletedSetup: false,
          rememberProfile: false,
          filiere: filieres[0]?.code ?? 'SMI',
          semestre: semestres[4] ?? semestres[0] ?? 'S5',
          groupe: groupes[0] ?? 'G1',
          reminderMinutes: 15,
          theme: 'auto',
          language: 'fr',
          ...parsed.prefs,
        },
        lastSyncAt: parsed.lastSyncAt ?? nowStamp(),
        filieres,
        semestres,
        groupes,
        rooms: (parsed.rooms ?? FSO_ROOMS).map((room) => {
          const seedRoom = FSO_ROOMS.find((r) => r.id === room.id);
          return {
            ...room,
            nameEn: room.nameEn || seedRoom?.nameEn,
            buildingEn: room.buildingEn || seedRoom?.buildingEn,
            imageUrl: resolveCurrentRoomImage(room),
          };
        }),
        serverSessions: (parsed.serverSessions ?? INITIAL_FSO_SESSIONS).map(enrichSessionEn),
        localSessions: (parsed.localSessions ?? INITIAL_FSO_SESSIONS).map(enrichSessionEn),
        alerts: (parsed.alerts ?? INITIAL_FSO_ALERTS).map((al) => {
          const seedAl = INITIAL_FSO_ALERTS.find((a) => a.id === al.id);
          return {
            ...al,
            titleEn: al.titleEn || seedAl?.titleEn,
            detailEn: al.detailEn || seedAl?.detailEn,
          };
        }),
        auditLogs: (parsed.auditLogs ?? []).map((log) => {
          if (log.actionEn) return log;
          if (log.id === 'log_init_1') {
            return { ...log, actionEn: 'Room change confirmed (C04 → B12)' };
          }
          if (log.id === 'log_init_2') {
            return { ...log, actionEn: 'Session cancelled' };
          }
          return log;
        }),
        adminUnlocked: Boolean(parsed.adminUnlocked),
        adminAccessCode: parsed.adminAccessCode || ADMIN_ACCESS_CODE,
      };
    }
  } catch {
    // ignore corrupted cache
  }
  return {
    prefs: {
      hasCompletedSetup: false,
      rememberProfile: false,
      filiere: 'SMI',
      semestre: 'S5',
      groupe: 'G1',
      reminderMinutes: 15,
      theme: 'auto',
      language: 'fr',
    },
    lastSyncAt: nowStamp(),
    filieres: FSO_FILIERES,
    semestres: FSO_SEMESTRES,
    groupes: FSO_GROUPES,
    rooms: FSO_ROOMS,
    serverSessions: INITIAL_FSO_SESSIONS,
    localSessions: INITIAL_FSO_SESSIONS,
    alerts: INITIAL_FSO_ALERTS,
    auditLogs: [
      {
        id: 'log_init_1',
        actionFr: 'Changement de salle validé (C04 → B12)',
        actionEn: 'Room change confirmed (C04 → B12)',
        actionAr: 'تأكيد تغيير القاعة (C04 ← B12)',
        target: 'SMI-M30 · G1',
        timestamp: '03/12 · 09:15',
      },
      {
        id: 'log_init_2',
        actionFr: 'Séance annulée',
        actionEn: 'Session cancelled',
        actionAr: 'إلغاء حصة',
        target: 'SMI-M33 · Amphi B',
        timestamp: '03/12 · 10:30',
      },
    ],
    adminUnlocked: false,
    adminAccessCode: ADMIN_ACCESS_CODE,
  };
}

interface ToastItem {
  id: string;
  text: string;
  tone: 'info' | 'success' | 'error';
}

interface FsoContextValue extends PersistedFsoState {
  offlineMode: boolean;
  t: (typeof UI_TEXT)[AppLanguage];
  toast: ToastItem | null;
  dismissToast: () => void;
  showToast: (text: string, tone?: 'info' | 'success' | 'error') => void;
  studentSessions: FsoSession[];
  pendingServerDiffs: number;
  isSyncing: boolean;
  completeOnboarding: (
    filiere: FiliereCode,
    semestre: SemestreCode,
    groupe: GroupeCode,
    rememberProfile?: boolean,
  ) => void;
  reopenOnboarding: () => void;
  updatePrefs: (patch: Partial<StudentPrefs>) => void;
  toggleSessionReminder: (sessionId: string) => void;
  syncNow: () => void;
  markAllAlertsRead: () => void;
  unlockAdmin: (code: string) => boolean;
  lockAdmin: () => void;
  ensureScopeSessions: (filiere: FiliereCode, semestre: SemestreCode, groupe: GroupeCode) => void;
  adminUpdateSession: (updated: FsoSession) => { ok: boolean; error?: string };
  adminAddSession: (
    newSession: Omit<FsoSession, 'id' | 'updatedAt'>,
  ) => { ok: boolean; error?: string };
  adminDeleteSession: (sessionId: string) => void;
  adminToggleCancelSession: (sessionId: string) => void;
  adminAddRoom: (room: Omit<FsoRoom, 'id'>) => void;
  adminUpdateRoom: (room: FsoRoom) => void;
  adminDeleteRoom: (roomId: string) => { ok: boolean; error?: string };
  adminPublishAnnouncement: (payload: {
    titleFr: string;
    titleEn?: string;
    titleAr: string;
    detailFr: string;
    detailEn?: string;
    detailAr: string;
  }) => void;
  adminDeleteAlert: (alertId: string) => void;
  adminClearAllAlerts: () => void;
  adminAddFiliere: (filiere: FiliereInfo) => { ok: boolean; error?: string };
  adminUpdateFiliere: (
    code: FiliereCode,
    patch: Omit<FiliereInfo, 'code'>,
  ) => { ok: boolean; error?: string };
  adminDeleteFiliere: (code: FiliereCode, forceCascade?: boolean) => { ok: boolean; error?: string };
  adminAddSemestre: (code: SemestreCode) => { ok: boolean; error?: string };
  adminDeleteSemestre: (
    code: SemestreCode,
    forceCascade?: boolean,
  ) => { ok: boolean; error?: string };
  adminAddGroupe: (code: GroupeCode) => { ok: boolean; error?: string };
  adminDeleteGroupe: (code: GroupeCode, forceCascade?: boolean) => { ok: boolean; error?: string };
  adminDuplicateScopeSessions: (
    from: { filiere: FiliereCode; semestre: SemestreCode; groupe: GroupeCode },
    to: { filiere: FiliereCode; semestre: SemestreCode; groupe: GroupeCode },
  ) => { ok: boolean; added: number; skipped: number; error?: string };
  adminClearScopeSessions: (scope: {
    filiere: FiliereCode;
    semestre: SemestreCode;
    groupe: GroupeCode;
  }) => number;
  adminChangeAccessCode: (newCode: string) => { ok: boolean; error?: string };
  adminExportBackupJson: () => string;
  adminImportBackupJson: (raw: string) => { ok: boolean; error?: string };
  adminPublishAllNow: () => void;
  resetAllData: () => void;
}

const FsoContext = createContext<FsoContextValue | null>(null);

export const FsoStoreProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [state, setState] = useState<PersistedFsoState>(loadState);
  const [offlineMode, setOfflineMode] = useState<boolean>(() =>
    typeof navigator !== 'undefined' ? !navigator.onLine : false,
  );
  const [toast, setToast] = useState<ToastItem | null>(null);
  const [isSyncing, setIsSyncing] = useState(false);
  const firedRemindersRef = useRef<Set<string>>(new Set());

  // Real browser network connectivity listener
  useEffect(() => {
    const onOnline = () => setOfflineMode(false);
    const onOffline = () => setOfflineMode(true);
    window.addEventListener('online', onOnline);
    window.addEventListener('offline', onOffline);
    return () => {
      window.removeEventListener('online', onOnline);
      window.removeEventListener('offline', onOffline);
    };
  }, []);

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(state));
    } catch {
      // ignore quota error
    }
  }, [state]);

  useEffect(() => {
    const root = document.documentElement;
    const apply = (isDark: boolean) => {
      root.classList.toggle('dark', isDark);
    };

    if (state.prefs.theme === 'dark') {
      apply(true);
      return;
    }
    if (state.prefs.theme === 'light') {
      apply(false);
      return;
    }
    const mq = window.matchMedia('(prefers-color-scheme: dark)');
    apply(mq.matches);
    const handler = (e: MediaQueryListEvent) => apply(e.matches);
    mq.addEventListener('change', handler);
    return () => mq.removeEventListener('change', handler);
  }, [state.prefs.theme]);

  useEffect(() => {
    const root = document.documentElement;
    root.lang = state.prefs.language;
    root.dir = state.prefs.language === 'ar' ? 'rtl' : 'ltr';
  }, [state.prefs.language]);

  useEffect(() => {
    if (!toast) return;
    const timer = setTimeout(() => setToast(null), 4000);
    return () => clearTimeout(timer);
  }, [toast]);

  const t = UI_TEXT[state.prefs.language];

  const showToast = (text: string, tone: 'info' | 'success' | 'error' = 'info') => {
    setToast({ id: String(Date.now()), text, tone });
  };

  const dismissToast = () => setToast(null);

  const ensureSelectionSeed = (
    sessions: FsoSession[],
    filiere: FiliereCode,
    semestre: SemestreCode,
    groupe: GroupeCode,
  ): FsoSession[] => {
    const exists = sessions.some(
      (s) => s.filiere === filiere && s.semestre === semestre && s.groupe === groupe,
    );
    if (exists) return sessions;
    return [...sessions, ...buildFallbackSessionsForSelection(filiere, semestre, groupe)];
  };

  const pushAudit = (
    logs: AdminAuditEntry[],
    actionFr: string,
    actionEn: string,
    actionAr: string,
    target: string,
  ): AdminAuditEntry[] => [
    {
      id: `log_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
      actionFr,
      actionEn,
      actionAr,
      target,
      timestamp: nowStamp(),
    },
    ...logs.slice(0, 29),
  ];

  const completeOnboarding = (
    filiere: FiliereCode,
    semestre: SemestreCode,
    groupe: GroupeCode,
    rememberProfile?: boolean,
  ) => {
    setState((prev) => ({
      ...prev,
      prefs: {
        ...prev.prefs,
        hasCompletedSetup: true,
        rememberProfile:
          rememberProfile !== undefined ? rememberProfile : Boolean(prev.prefs.rememberProfile),
        filiere,
        semestre,
        groupe,
      },
      serverSessions: ensureSelectionSeed(prev.serverSessions, filiere, semestre, groupe),
      localSessions: ensureSelectionSeed(prev.localSessions, filiere, semestre, groupe),
    }));
  };

  const reopenOnboarding = () => {
    setState((prev) => ({
      ...prev,
      prefs: { ...prev.prefs, hasCompletedSetup: false },
    }));
  };

  const updatePrefs = (patch: Partial<StudentPrefs>) => {
    setState((prev) => ({
      ...prev,
      prefs: { ...prev.prefs, ...patch },
    }));
  };

  const toggleSessionReminder = (sessionId: string) => {
    const target = state.localSessions.find((s) => s.id === sessionId);
    const enabling = target ? !target.reminderEnabled : false;
    if (
      enabling &&
      typeof window !== 'undefined' &&
      'Notification' in window &&
      Notification.permission === 'default'
    ) {
      try {
        Notification.requestPermission().catch(() => {
          // ignore blocked permissions inside sandboxed frames
        });
      } catch {
        // ignore unsupported promise style
      }
    }

    setState((prev) => ({
      ...prev,
      localSessions: prev.localSessions.map((s) =>
        s.id === sessionId ? { ...s, reminderEnabled: !s.reminderEnabled } : s,
      ),
      serverSessions: prev.serverSessions.map((s) =>
        s.id === sessionId ? { ...s, reminderEnabled: !s.reminderEnabled } : s,
      ),
    }));
  };

  const pendingServerDiffs = useMemo(() => {
    const { filiere, semestre, groupe } = state.prefs;
    const srv = state.serverSessions.filter(
      (s) => s.filiere === filiere && s.semestre === semestre && s.groupe === groupe,
    );
    const locForScope = state.localSessions.filter(
      (s) => s.filiere === filiere && s.semestre === semestre && s.groupe === groupe,
    );
    let diffs = 0;
    srv.forEach((s) => {
      const loc = state.localSessions.find((l) => l.id === s.id);
      if (
        !loc ||
        loc.roomId !== s.roomId ||
        loc.dayIndex !== s.dayIndex ||
        loc.startHour !== s.startHour ||
        loc.status !== s.status ||
        loc.teacher !== s.teacher ||
        loc.moduleFr !== s.moduleFr
      ) {
        diffs++;
      }
    });
    locForScope.forEach((l) => {
      if (!srv.some((s) => s.id === l.id)) diffs++;
    });
    return diffs;
  }, [state.serverSessions, state.localSessions, state.prefs]);

  const computeSyncAlerts = (
    serverList: FsoSession[],
    localList: FsoSession[],
    roomsList: FsoRoom[],
    stamp: string,
  ): FsoAlert[] => {
    const newAlerts: FsoAlert[] = [];

    serverList.forEach((srv) => {
      const loc = localList.find((l) => l.id === srv.id);
      const moduleEn = getModuleLabel(srv, 'en');
      if (!loc) {
        const rm = roomsList.find((r) => r.id === srv.roomId);
        newAlerts.push({
          id: `al_${Date.now()}_${srv.id}_add`,
          kind: 'restored',
          sessionId: srv.id,
          titleFr: `Nouvelle séance : ${srv.moduleFr}`,
          titleEn: `New session: ${moduleEn}`,
          titleAr: `حصة جديدة: ${srv.moduleAr}`,
          detailFr: `${DAYS_I18N.fr[srv.dayIndex]} à ${formatFsoHour(srv.startHour)} (${
            rm?.name ?? srv.roomId
          }).`,
          detailEn: `${DAYS_I18N.en[srv.dayIndex]} at ${formatFsoHour(srv.startHour)} (${
            rm?.nameEn ?? rm?.name ?? srv.roomId
          }).`,
          detailAr: `${DAYS_I18N.ar[srv.dayIndex]} على الساعة ${formatFsoHour(srv.startHour)} (${
            rm?.nameAr ?? srv.roomId
          }).`,
          timestamp: stamp,
          read: false,
        });
        return;
      }

      if (loc.status !== srv.status && srv.status === 'cancelled') {
        newAlerts.push({
          id: `al_${Date.now()}_${srv.id}_c`,
          kind: 'cancelled',
          sessionId: srv.id,
          titleFr: `Séance annulée : ${srv.moduleFr}`,
          titleEn: `Session cancelled: ${moduleEn}`,
          titleAr: `إلغاء الحصة: ${srv.moduleAr}`,
          detailFr: `Cette séance a été annulée par la scolarité.`,
          detailEn: `This session has been cancelled by the academic office.`,
          detailAr: `تم إلغاء هذه الحصة من طرف مصلحة الشؤون الطلابية.`,
          timestamp: stamp,
          read: false,
        });
        return;
      }

      if (loc.status === 'cancelled' && srv.status !== 'cancelled') {
        newAlerts.push({
          id: `al_${Date.now()}_${srv.id}_r`,
          kind: 'restored',
          sessionId: srv.id,
          titleFr: `Séance rétablie : ${srv.moduleFr}`,
          titleEn: `Session restored: ${moduleEn}`,
          titleAr: `استئناف الحصة: ${srv.moduleAr}`,
          detailFr: `La séance du ${DAYS_I18N.fr[srv.dayIndex]} à ${formatFsoHour(
            srv.startHour,
          )} est maintenue.`,
          detailEn: `The ${DAYS_I18N.en[srv.dayIndex]} ${formatFsoHour(
            srv.startHour,
          )} session has been restored.`,
          detailAr: `تم تأكيد برمجة الحصة ليوم ${DAYS_I18N.ar[srv.dayIndex]} على الساعة ${formatFsoHour(
            srv.startHour,
          )}.`,
          timestamp: stamp,
          read: false,
        });
        return;
      }

      const roomChanged = loc.roomId !== srv.roomId;
      const timeChanged = loc.dayIndex !== srv.dayIndex || loc.startHour !== srv.startHour;
      if (roomChanged || timeChanged) {
        const oldRoom = roomsList.find((r) => r.id === loc.roomId);
        const newRoom = roomsList.find((r) => r.id === srv.roomId);
        newAlerts.push({
          id: `al_${Date.now()}_${srv.id}`,
          kind: 'room_changed',
          sessionId: srv.id,
          titleFr: roomChanged
            ? `Salle modifiée : ${srv.moduleFr}`
            : `Horaire modifié : ${srv.moduleFr}`,
          titleEn: roomChanged ? `Room changed: ${moduleEn}` : `Time updated: ${moduleEn}`,
          titleAr: roomChanged ? `تغيير القاعة: ${srv.moduleAr}` : `تغيير التوقيت: ${srv.moduleAr}`,
          detailFr: `${
            roomChanged
              ? `Déplacé de ${oldRoom?.name ?? loc.roomId} vers ${newRoom?.name ?? srv.roomId}. `
              : ''
          }${
            timeChanged
              ? `Nouvel horaire : ${DAYS_I18N.fr[srv.dayIndex]} ${formatFsoHour(
                  srv.startHour,
                )}–${formatFsoHour(srv.endHour)}.`
              : ''
          }`.trim(),
          detailEn: `${
            roomChanged
              ? `Moved from ${oldRoom?.nameEn ?? oldRoom?.name ?? loc.roomId} to ${
                  newRoom?.nameEn ?? newRoom?.name ?? srv.roomId
                }. `
              : ''
          }${
            timeChanged
              ? `New schedule: ${DAYS_I18N.en[srv.dayIndex]} ${formatFsoHour(
                  srv.startHour,
                )}–${formatFsoHour(srv.endHour)}.`
              : ''
          }`.trim(),
          detailAr: `${
            roomChanged
              ? `نُقلت من ${oldRoom?.nameAr ?? loc.roomId} إلى ${newRoom?.nameAr ?? srv.roomId}. `
              : ''
          }${
            timeChanged
              ? `التوقيت الجديد: ${DAYS_I18N.ar[srv.dayIndex]} ${formatFsoHour(
                  srv.startHour,
                )}–${formatFsoHour(srv.endHour)}.`
              : ''
          }`.trim(),
          timestamp: stamp,
          read: false,
        });
      }
    });

    return newAlerts;
  };

  const syncNow = () => {
    setIsSyncing(true);
    setTimeout(() => setIsSyncing(false), 480);

    if (offlineMode) {
      showToast(
        tr(
          state.prefs.language,
          `Hors ligne · affichage des données du ${state.lastSyncAt}.`,
          `Offline · showing cached data from ${state.lastSyncAt}.`,
          `بدون اتصال · عرض النسخة المحلية (${state.lastSyncAt}).`,
        ),
        'info',
      );
      return;
    }

    const stamp = nowStamp();
    const newAlerts = computeSyncAlerts(
      state.serverSessions,
      state.localSessions,
      state.rooms,
      stamp,
    );

    setState((prev) => ({
      ...prev,
      localSessions: prev.serverSessions.map((s) => {
        const old = prev.localSessions.find((l) => l.id === s.id);
        return old ? { ...s, reminderEnabled: old.reminderEnabled } : s;
      }),
      lastSyncAt: stamp,
      alerts: [...newAlerts, ...prev.alerts],
    }));

    showToast(
      newAlerts.length > 0
        ? tr(
            state.prefs.language,
            `Planning actualisé · ${newAlerts.length} changement(s) reçu(s).`,
            `Schedule updated · ${newAlerts.length} change(s) received.`,
            `تم التحديث بنجاح (${newAlerts.length} مستجدات).`,
          )
        : tr(
            state.prefs.language,
            `Emploi du temps à jour (${stamp}).`,
            `Timetable up to date (${stamp}).`,
            `الجدول محدث ولا توجد تغييرات جديدة (${stamp}).`,
          ),
      'success',
    );
  };

  const markAllAlertsRead = () => {
    setState((prev) => ({
      ...prev,
      alerts: prev.alerts.map((a) => ({ ...a, read: true })),
    }));
  };

  const unlockAdmin = (code: string): boolean => {
    const expected = (state.adminAccessCode || ADMIN_ACCESS_CODE).trim().toUpperCase();
    if (code.trim().toUpperCase() === expected) {
      setState((prev) => ({ ...prev, adminUnlocked: true }));
      showToast(
        tr(
          state.prefs.language,
          'Session administration ouverte.',
          'Administration session opened.',
          'تم فتح بوابة الإدارة.',
        ),
        'success',
      );
      return true;
    }
    showToast(
      tr(
        state.prefs.language,
        'Code d’accès incorrect.',
        'Incorrect access code.',
        'رمز الولوج غير صحيح.',
      ),
      'error',
    );
    return false;
  };

  const lockAdmin = () => {
    setState((prev) => ({ ...prev, adminUnlocked: false }));
  };

  const checkSessionConflicts = (
    candidate: FsoSession,
    excludeId?: string,
  ): string | null => {
    if (candidate.status === 'cancelled') return null;

    const roomCollision = state.serverSessions.find(
      (other) =>
        other.id !== excludeId &&
        other.status !== 'cancelled' &&
        other.dayIndex === candidate.dayIndex &&
        other.roomId === candidate.roomId &&
        hoursOverlap(candidate.startHour, candidate.endHour, other.startHour, other.endHour),
    );
    if (roomCollision) {
      const room = state.rooms.find((r) => r.id === candidate.roomId);
      const roomName = getRoomLabel(room, state.prefs.language) || candidate.roomId;
      return `${t.adminConflictError} (${roomName} · ${roomCollision.moduleCode})`;
    }

    const teacherCollision = state.serverSessions.find(
      (other) =>
        other.id !== excludeId &&
        other.status !== 'cancelled' &&
        other.dayIndex === candidate.dayIndex &&
        other.teacher.trim().toLowerCase() === candidate.teacher.trim().toLowerCase() &&
        hoursOverlap(candidate.startHour, candidate.endHour, other.startHour, other.endHour),
    );
    if (teacherCollision) {
      return `${t.adminTeacherConflictError} (${teacherCollision.teacher} · ${teacherCollision.moduleCode})`;
    }

    const groupCollision = state.serverSessions.find(
      (other) =>
        other.id !== excludeId &&
        other.status !== 'cancelled' &&
        other.dayIndex === candidate.dayIndex &&
        other.filiere === candidate.filiere &&
        other.semestre === candidate.semestre &&
        other.groupe === candidate.groupe &&
        hoursOverlap(candidate.startHour, candidate.endHour, other.startHour, other.endHour),
    );
    if (groupCollision) {
      return `${t.adminGroupConflictError} (${groupCollision.moduleCode})`;
    }

    return null;
  };

  const adminUpdateSession = (updated: FsoSession): { ok: boolean; error?: string } => {
    const conflict = checkSessionConflicts(updated, updated.id);
    if (conflict) {
      showToast(conflict, 'error');
      return { ok: false, error: conflict };
    }

    const oldSrv = state.serverSessions.find((s) => s.id === updated.id);
    const roomChanged = oldSrv && oldSrv.roomId !== updated.roomId;
    const finalized: FsoSession = {
      ...updated,
      status: roomChanged && updated.status === 'active' ? 'room_changed' : updated.status,
      previousRoomId: roomChanged ? oldSrv.roomId : updated.previousRoomId,
      updatedAt: nowStamp(),
    };

    setState((prev) => ({
      ...prev,
      serverSessions: prev.serverSessions.map((s) => (s.id === finalized.id ? finalized : s)),
      auditLogs: pushAudit(
        prev.auditLogs,
        roomChanged ? 'Séance déplacée' : 'Séance modifiée',
        roomChanged ? 'Session moved' : 'Session updated',
        roomChanged ? 'نقل قاعة حصة' : 'تعديل حصة',
        `${finalized.moduleCode} · ${finalized.filiere} ${finalized.semestre} ${finalized.groupe}`,
      ),
    }));
    showToast(t.adminSavedOk, 'success');
    return { ok: true };
  };

  const adminAddSession = (
    newSession: Omit<FsoSession, 'id' | 'updatedAt'>,
  ): { ok: boolean; error?: string } => {
    const candidate: FsoSession = {
      ...newSession,
      id: `fso_add_${Date.now()}`,
      updatedAt: nowStamp(),
    };
    const conflict = checkSessionConflicts(candidate);
    if (conflict) {
      showToast(conflict, 'error');
      return { ok: false, error: conflict };
    }

    setState((prev) => ({
      ...prev,
      serverSessions: [...prev.serverSessions, candidate],
      auditLogs: pushAudit(
        prev.auditLogs,
        'Nouvelle séance créée',
        'New session created',
        'إنشاء حصة جديدة',
        `${candidate.moduleFr} · ${candidate.filiere} ${candidate.semestre} ${candidate.groupe}`,
      ),
    }));
    showToast(t.adminSavedOk, 'success');
    return { ok: true };
  };

  const ensureScopeSessions = (
    filiere: FiliereCode,
    semestre: SemestreCode,
    groupe: GroupeCode,
  ) => {
    setState((prev) => ({
      ...prev,
      serverSessions: ensureSelectionSeed(prev.serverSessions, filiere, semestre, groupe),
      localSessions: ensureSelectionSeed(prev.localSessions, filiere, semestre, groupe),
    }));
  };

  const adminDeleteSession = (sessionId: string) => {
    setState((prev) => {
      const target = prev.serverSessions.find((s) => s.id === sessionId);
      return {
        ...prev,
        serverSessions: prev.serverSessions.filter((s) => s.id !== sessionId),
        auditLogs: target
          ? pushAudit(
              prev.auditLogs,
              'Séance supprimée',
              'Session deleted',
              'حذف حصة',
              `${target.moduleCode} · ${target.filiere} ${target.semestre}`,
            )
          : prev.auditLogs,
      };
    });
    showToast(
      tr(state.prefs.language, 'Séance supprimée.', 'Session deleted.', 'تم حذف الحصة.'),
      'info',
    );
  };

  const adminToggleCancelSession = (sessionId: string) => {
    setState((prev) => {
      const target = prev.serverSessions.find((s) => s.id === sessionId);
      const nextCancelled = target?.status !== 'cancelled';
      return {
        ...prev,
        serverSessions: prev.serverSessions.map((s) =>
          s.id === sessionId
            ? {
                ...s,
                status: s.status === 'cancelled' ? 'active' : 'cancelled',
                updatedAt: nowStamp(),
              }
            : s,
        ),
        auditLogs: target
          ? pushAudit(
              prev.auditLogs,
              nextCancelled ? 'Séance annulée' : 'Séance rétablie',
              nextCancelled ? 'Session cancelled' : 'Session restored',
              nextCancelled ? 'إلغاء حصة' : 'استئناف حصة',
              `${target.moduleCode} · ${target.filiere} ${target.semestre}`,
            )
          : prev.auditLogs,
      };
    });
    showToast(t.adminSavedOk, 'info');
  };

  const adminAddRoom = (room: Omit<FsoRoom, 'id'>) => {
    const newRoom: FsoRoom = {
      ...room,
      id: `room_${Date.now()}`,
    };
    setState((prev) => ({
      ...prev,
      rooms: [...prev.rooms, newRoom],
      auditLogs: pushAudit(
        prev.auditLogs,
        'Local ajouté',
        'Room added',
        'إضافة قاعة جديدة',
        `${newRoom.name} (${newRoom.capacity})`,
      ),
    }));
    showToast(t.adminSavedOk, 'success');
  };

  const adminUpdateRoom = (room: FsoRoom) => {
    setState((prev) => ({
      ...prev,
      rooms: prev.rooms.map((r) => (r.id === room.id ? room : r)),
      auditLogs: pushAudit(
        prev.auditLogs,
        'Local mis à jour',
        'Room updated',
        'تحديث بيانات قاعة',
        `${room.name} (${room.capacity})`,
      ),
    }));
    showToast(t.adminSavedOk, 'success');
  };

  const adminDeleteRoom = (roomId: string): { ok: boolean; error?: string } => {
    const inUse = state.serverSessions.some(
      (s) => s.roomId === roomId && s.status !== 'cancelled',
    );
    if (inUse) {
      const err = tr(
        state.prefs.language,
        'Impossible de supprimer : des séances actives utilisent ce local.',
        'Cannot delete: active sessions are assigned to this room.',
        'لا يمكن حذف هذه القاعة لأنها مرتبطة بحصص مبرمجة.',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    setState((prev) => {
      const target = prev.rooms.find((r) => r.id === roomId);
      return {
        ...prev,
        rooms: prev.rooms.filter((r) => r.id !== roomId),
        auditLogs: target
          ? pushAudit(prev.auditLogs, 'Local supprimé', 'Room deleted', 'حذف قاعة', target.name)
          : prev.auditLogs,
      };
    });
    showToast(
      tr(state.prefs.language, 'Local supprimé.', 'Room deleted.', 'تم حذف القاعة.'),
      'info',
    );
    return { ok: true };
  };

  const adminPublishAnnouncement = (payload: {
    titleFr: string;
    titleEn?: string;
    titleAr: string;
    detailFr: string;
    detailEn?: string;
    detailAr: string;
  }) => {
    const stamp = nowStamp();
    const alert: FsoAlert = {
      id: `al_pub_${Date.now()}`,
      kind: 'info',
      titleFr: payload.titleFr,
      titleEn: payload.titleEn || payload.titleFr,
      titleAr: payload.titleAr || payload.titleFr,
      detailFr: payload.detailFr,
      detailEn: payload.detailEn || payload.detailFr,
      detailAr: payload.detailAr || payload.detailFr,
      timestamp: stamp,
      read: false,
    };
    setState((prev) => ({
      ...prev,
      alerts: [alert, ...prev.alerts],
      auditLogs: pushAudit(
        prev.auditLogs,
        'Annonce publiée aux étudiants',
        'Announcement published to students',
        'نشر إعلان للطلبة',
        payload.titleFr,
      ),
    }));
    showToast(
      tr(
        state.prefs.language,
        'Annonce publiée.',
        'Announcement published.',
        'تم نشر الإعلان للطلبة.',
      ),
      'success',
    );
  };

  const adminDeleteAlert = (alertId: string) => {
    setState((prev) => ({
      ...prev,
      alerts: prev.alerts.filter((a) => a.id !== alertId),
    }));
  };

  const adminClearAllAlerts = () => {
    setState((prev) => ({
      ...prev,
      alerts: [],
      auditLogs: pushAudit(
        prev.auditLogs,
        'Annonces effacées',
        'All notices cleared',
        'مسح جميع الإعلانات',
        `${prev.alerts.length}`,
      ),
    }));
    showToast(
      tr(state.prefs.language, 'Annonces effacées.', 'All notices cleared.', 'تم مسح الإعلانات.'),
      'info',
    );
  };

  const adminAddFiliere = (filiere: FiliereInfo): { ok: boolean; error?: string } => {
    const cleanCode = filiere.code.trim().toUpperCase().replace(/\s+/g, '-');
    if (!cleanCode || !filiere.nameFr.trim()) {
      const err = tr(
        state.prefs.language,
        'Code et intitulé requis.',
        'Code and program title are required.',
        'الرمز واسم المسلك مطلوبان.',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    if (state.filieres.some((f) => f.code.toUpperCase() === cleanCode)) {
      const err = tr(
        state.prefs.language,
        `La filière ${cleanCode} existe déjà.`,
        `Program ${cleanCode} already exists.`,
        `المسلك ${cleanCode} موجود بالفعل.`,
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    const created: FiliereInfo = {
      code: cleanCode,
      nameFr: filiere.nameFr.trim(),
      nameEn: filiere.nameEn.trim() || filiere.nameFr.trim(),
      nameAr: filiere.nameAr.trim() || filiere.nameFr.trim(),
      departmentFr: filiere.departmentFr.trim() || 'Département des Sciences',
      departmentEn: filiere.departmentEn.trim() || filiere.departmentFr.trim() || 'Science Department',
      departmentAr: filiere.departmentAr.trim() || 'شعبة العلوم',
    };
    setState((prev) => ({
      ...prev,
      filieres: [...prev.filieres, created],
      auditLogs: pushAudit(
        prev.auditLogs,
        'Filière ajoutée',
        'Program added',
        'إضافة مسلك جديد',
        `${created.code} · ${created.nameFr}`,
      ),
    }));
    showToast(t.adminSavedOk, 'success');
    return { ok: true };
  };

  const adminUpdateFiliere = (
    code: FiliereCode,
    patch: Omit<FiliereInfo, 'code'>,
  ): { ok: boolean; error?: string } => {
    if (!patch.nameFr.trim()) {
      const err = tr(
        state.prefs.language,
        'L’intitulé de la filière est requis.',
        'Program title is required.',
        'اسم المسلك مطلوب.',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    setState((prev) => ({
      ...prev,
      filieres: prev.filieres.map((f) =>
        f.code === code
          ? {
              ...f,
              nameFr: patch.nameFr.trim(),
              nameEn: patch.nameEn.trim() || patch.nameFr.trim(),
              nameAr: patch.nameAr.trim() || patch.nameFr.trim(),
              departmentFr: patch.departmentFr.trim() || f.departmentFr,
              departmentEn: patch.departmentEn.trim() || patch.departmentFr.trim() || f.departmentEn,
              departmentAr: patch.departmentAr.trim() || f.departmentAr,
            }
          : f,
      ),
      auditLogs: pushAudit(
        prev.auditLogs,
        'Filière mise à jour',
        'Program updated',
        'تحديث مسلك',
        `${code} · ${patch.nameFr.trim()}`,
      ),
    }));
    showToast(t.adminSavedOk, 'success');
    return { ok: true };
  };

  const adminDeleteFiliere = (
    code: FiliereCode,
    forceCascade = false,
  ): { ok: boolean; error?: string } => {
    if (state.filieres.length <= 1) {
      const err = tr(
        state.prefs.language,
        'Impossible de supprimer la dernière filière.',
        'Cannot delete the last remaining program.',
        'لا يمكن حذف آخر مسلك متاح.',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    const usedCount = state.serverSessions.filter((s) => s.filiere === code).length;
    if (usedCount > 0 && !forceCascade) {
      const err = tr(
        state.prefs.language,
        `${usedCount} séance(s) liée(s) à ${code}. Confirmez la suppression complète.`,
        `${usedCount} session(s) linked to ${code}. Confirm full removal.`,
        `توجد ${usedCount} حصة مرتبطة بالمسلك ${code}. يرجى تأكيد الحذف الشامل.`,
      );
      return { ok: false, error: err };
    }
    const fallbackFiliere = state.filieres.find((f) => f.code !== code)?.code ?? state.filieres[0].code;
    setState((prev) => ({
      ...prev,
      filieres: prev.filieres.filter((f) => f.code !== code),
      serverSessions: prev.serverSessions.filter((s) => s.filiere !== code),
      localSessions: prev.localSessions.filter((s) => s.filiere !== code),
      prefs:
        prev.prefs.filiere === code ? { ...prev.prefs, filiere: fallbackFiliere } : prev.prefs,
      auditLogs: pushAudit(
        prev.auditLogs,
        'Filière supprimée',
        'Program deleted',
        'حذف مسلك',
        usedCount > 0 ? `${code} (+${usedCount} séances)` : code,
      ),
    }));
    showToast(
      tr(state.prefs.language, 'Filière supprimée.', 'Program deleted.', 'تم حذف المسلك.'),
      'info',
    );
    return { ok: true };
  };

  const adminAddSemestre = (code: SemestreCode): { ok: boolean; error?: string } => {
    const clean = code.trim().toUpperCase().replace(/\s+/g, '');
    if (!clean) {
      const err = tr(
        state.prefs.language,
        'Code du semestre requis (ex. S7).',
        'Semester code required (e.g. S7).',
        'رمز الفصل مطلوب (مثال S7).',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    if (state.semestres.some((s) => s.toUpperCase() === clean)) {
      const err = tr(
        state.prefs.language,
        `Le semestre ${clean} existe déjà.`,
        `Semester ${clean} already exists.`,
        `الفصل ${clean} موجود بالفعل.`,
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    setState((prev) => ({
      ...prev,
      semestres: [...prev.semestres, clean],
      auditLogs: pushAudit(
        prev.auditLogs,
        'Semestre ajouté',
        'Semester added',
        'إضافة فصل جديد',
        clean,
      ),
    }));
    showToast(t.adminSavedOk, 'success');
    return { ok: true };
  };

  const adminDeleteSemestre = (
    code: SemestreCode,
    forceCascade = false,
  ): { ok: boolean; error?: string } => {
    if (state.semestres.length <= 1) {
      const err = tr(
        state.prefs.language,
        'Impossible de supprimer le dernier semestre.',
        'Cannot delete the last semester.',
        'لا يمكن حذف آخر فصل متاح.',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    const usedCount = state.serverSessions.filter((s) => s.semestre === code).length;
    if (usedCount > 0 && !forceCascade) {
      const err = tr(
        state.prefs.language,
        `${usedCount} séance(s) utilisent ${code}. Confirmez la suppression complète.`,
        `${usedCount} session(s) use ${code}. Confirm full removal.`,
        `توجد ${usedCount} حصة مرتبطة بالفصل ${code}. يرجى تأكيد الحذف الشامل.`,
      );
      return { ok: false, error: err };
    }
    const fallbackSem = state.semestres.find((s) => s !== code) ?? state.semestres[0];
    setState((prev) => ({
      ...prev,
      semestres: prev.semestres.filter((s) => s !== code),
      serverSessions: prev.serverSessions.filter((s) => s.semestre !== code),
      localSessions: prev.localSessions.filter((s) => s.semestre !== code),
      prefs: prev.prefs.semestre === code ? { ...prev.prefs, semestre: fallbackSem } : prev.prefs,
      auditLogs: pushAudit(
        prev.auditLogs,
        'Semestre supprimé',
        'Semester deleted',
        'حذف فصل',
        code,
      ),
    }));
    showToast(
      tr(state.prefs.language, 'Semestre supprimé.', 'Semester deleted.', 'تم حذف الفصل.'),
      'info',
    );
    return { ok: true };
  };

  const adminAddGroupe = (code: GroupeCode): { ok: boolean; error?: string } => {
    const clean = code.trim().toUpperCase().replace(/\s+/g, '-');
    if (!clean) {
      const err = tr(
        state.prefs.language,
        'Code du groupe requis (ex. G4).',
        'Group code required (e.g. G4).',
        'رمز الفوج مطلوب (مثال G4).',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    if (state.groupes.some((g) => g.toUpperCase() === clean)) {
      const err = tr(
        state.prefs.language,
        `Le groupe ${clean} existe déjà.`,
        `Group ${clean} already exists.`,
        `الفوج ${clean} موجود بالفعل.`,
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    setState((prev) => ({
      ...prev,
      groupes: [...prev.groupes, clean],
      auditLogs: pushAudit(
        prev.auditLogs,
        'Groupe ajouté',
        'Group added',
        'إضافة فوج جديد',
        clean,
      ),
    }));
    showToast(t.adminSavedOk, 'success');
    return { ok: true };
  };

  const adminDeleteGroupe = (
    code: GroupeCode,
    forceCascade = false,
  ): { ok: boolean; error?: string } => {
    if (state.groupes.length <= 1) {
      const err = tr(
        state.prefs.language,
        'Impossible de supprimer le dernier groupe.',
        'Cannot delete the last group.',
        'لا يمكن حذف آخر فوج متاح.',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    const usedCount = state.serverSessions.filter((s) => s.groupe === code).length;
    if (usedCount > 0 && !forceCascade) {
      const err = tr(
        state.prefs.language,
        `${usedCount} séance(s) utilisent ${code}. Confirmez la suppression complète.`,
        `${usedCount} session(s) use ${code}. Confirm full removal.`,
        `توجد ${usedCount} حصة مرتبطة بالفوج ${code}. يرجى تأكيد الحذف الشامل.`,
      );
      return { ok: false, error: err };
    }
    const fallbackGrp = state.groupes.find((g) => g !== code) ?? state.groupes[0];
    setState((prev) => ({
      ...prev,
      groupes: prev.groupes.filter((g) => g !== code),
      serverSessions: prev.serverSessions.filter((s) => s.groupe !== code),
      localSessions: prev.localSessions.filter((s) => s.groupe !== code),
      prefs: prev.prefs.groupe === code ? { ...prev.prefs, groupe: fallbackGrp } : prev.prefs,
      auditLogs: pushAudit(
        prev.auditLogs,
        'Groupe supprimé',
        'Group deleted',
        'حذف فوج',
        code,
      ),
    }));
    showToast(
      tr(state.prefs.language, 'Groupe supprimé.', 'Group deleted.', 'تم حذف الفوج.'),
      'info',
    );
    return { ok: true };
  };

  const adminDuplicateScopeSessions = (
    from: { filiere: FiliereCode; semestre: SemestreCode; groupe: GroupeCode },
    to: { filiere: FiliereCode; semestre: SemestreCode; groupe: GroupeCode },
  ): { ok: boolean; added: number; skipped: number; error?: string } => {
    if (
      from.filiere === to.filiere &&
      from.semestre === to.semestre &&
      from.groupe === to.groupe
    ) {
      const err = tr(
        state.prefs.language,
        'La source et la destination doivent être différentes.',
        'Source and destination must differ.',
        'يجب أن يكون المصدر والوجهة مختلفين.',
      );
      showToast(err, 'error');
      return { ok: false, added: 0, skipped: 0, error: err };
    }
    const seededServer = ensureSelectionSeed(
      state.serverSessions,
      from.filiere,
      from.semestre,
      from.groupe,
    );
    const sourceList = seededServer.filter(
      (s) =>
        s.filiere === from.filiere &&
        s.semestre === from.semestre &&
        s.groupe === from.groupe,
    );
    if (sourceList.length === 0) {
      const err = tr(
        state.prefs.language,
        'Aucune séance dans le parcours source à dupliquer.',
        'No sessions in the source track to clone.',
        'لا توجد حصص في المسار المصدر لنسخها.',
      );
      showToast(err, 'error');
      return { ok: false, added: 0, skipped: 0, error: err };
    }

    const cloned: FsoSession[] = [];
    let skipped = 0;
    const stamp = nowStamp();
    sourceList.forEach((src, i) => {
      const existingGroupConflict = seededServer.some(
        (other) =>
          other.status !== 'cancelled' &&
          other.filiere === to.filiere &&
          other.semestre === to.semestre &&
          other.groupe === to.groupe &&
          other.dayIndex === src.dayIndex &&
          hoursOverlap(src.startHour, src.endHour, other.startHour, other.endHour),
      );
      if (existingGroupConflict) {
        skipped++;
        return;
      }
      cloned.push({
        ...src,
        id: `fso_clone_${Date.now()}_${i}_${Math.random().toString(36).slice(2, 5)}`,
        filiere: to.filiere,
        semestre: to.semestre,
        groupe: to.groupe,
        updatedAt: stamp,
      });
    });

    setState((prev) => ({
      ...prev,
      serverSessions: [...seededServer, ...cloned],
      auditLogs: pushAudit(
        prev.auditLogs,
        'Emploi du temps dupliqué',
        'Timetable cloned',
        'نسخ جدول الحصص',
        `${from.filiere} ${from.semestre} ${from.groupe} → ${to.filiere} ${to.semestre} ${to.groupe} (${cloned.length})`,
      ),
    }));
    showToast(
      tr(
        state.prefs.language,
        `${cloned.length} séance(s) copiée(s)${skipped > 0 ? ` (${skipped} ignorée(s))` : ''}.`,
        `${cloned.length} session(s) cloned${skipped > 0 ? ` (${skipped} skipped)` : ''}.`,
        `تم نسخ ${cloned.length} حصة.`,
      ),
      'success',
    );
    return { ok: true, added: cloned.length, skipped };
  };

  const adminClearScopeSessions = (scope: {
    filiere: FiliereCode;
    semestre: SemestreCode;
    groupe: GroupeCode;
  }): number => {
    const count = state.serverSessions.filter(
      (s) =>
        s.filiere === scope.filiere &&
        s.semestre === scope.semestre &&
        s.groupe === scope.groupe,
    ).length;
    setState((prev) => ({
      ...prev,
      serverSessions: prev.serverSessions.filter(
        (s) =>
          !(
            s.filiere === scope.filiere &&
            s.semestre === scope.semestre &&
            s.groupe === scope.groupe
          ),
      ),
      auditLogs: pushAudit(
        prev.auditLogs,
        'Emploi du temps vidé',
        'Group timetable cleared',
        'تفريغ جدول الفوج',
        `${scope.filiere} ${scope.semestre} ${scope.groupe} (${count})`,
      ),
    }));
    showToast(
      tr(
        state.prefs.language,
        `${count} séance(s) supprimée(s).`,
        `${count} session(s) removed.`,
        `تم حذف ${count} حصة.`,
      ),
      'info',
    );
    return count;
  };

  const adminChangeAccessCode = (newCode: string): { ok: boolean; error?: string } => {
    const clean = newCode.trim().toUpperCase();
    if (clean.length < 4) {
      const err = tr(
        state.prefs.language,
        'Le code doit contenir au moins 4 caractères.',
        'Access code must be at least 4 characters.',
        'يجب أن يحتوي الرمز على 4 أحرف على الأقل.',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
    setState((prev) => ({
      ...prev,
      adminAccessCode: clean,
      auditLogs: pushAudit(
        prev.auditLogs,
        'Code d’accès administration modifié',
        'Admin access code updated',
        'تغيير رمز ولوج الإدارة',
        '••••••',
      ),
    }));
    showToast(
      tr(
        state.prefs.language,
        'Nouveau code d’accès enregistré.',
        'New access code saved.',
        'تم حفظ رمز الولوج الجديد.',
      ),
      'success',
    );
    return { ok: true };
  };

  const adminExportBackupJson = (): string => {
    return JSON.stringify(
      {
        version: 3,
        exportedAt: new Date().toISOString(),
        filieres: state.filieres,
        semestres: state.semestres,
        groupes: state.groupes,
        rooms: state.rooms,
        serverSessions: state.serverSessions,
        alerts: state.alerts,
      },
      null,
      2,
    );
  };

  const adminImportBackupJson = (raw: string): { ok: boolean; error?: string } => {
    try {
      const data = JSON.parse(raw);
      if (!data || !Array.isArray(data.filieres) || !Array.isArray(data.serverSessions)) {
        throw new Error('Invalid structure');
      }
      setState((prev) => ({
        ...prev,
        filieres: data.filieres.length > 0 ? data.filieres : prev.filieres,
        semestres:
          Array.isArray(data.semestres) && data.semestres.length > 0
            ? data.semestres
            : prev.semestres,
        groupes:
          Array.isArray(data.groupes) && data.groupes.length > 0 ? data.groupes : prev.groupes,
        rooms: Array.isArray(data.rooms) && data.rooms.length > 0 ? data.rooms : prev.rooms,
        serverSessions: data.serverSessions,
        localSessions: data.serverSessions,
        alerts: Array.isArray(data.alerts) ? data.alerts : prev.alerts,
        lastSyncAt: nowStamp(),
        auditLogs: pushAudit(
          prev.auditLogs,
          'Sauvegarde importée',
          'Backup imported',
          'استيراد نسخة احتياطية',
          `${data.serverSessions.length} séances`,
        ),
      }));
      showToast(
        tr(
          state.prefs.language,
          'Données importées avec succès.',
          'Backup imported successfully.',
          'تم استيراد البيانات بنجاح.',
        ),
        'success',
      );
      return { ok: true };
    } catch {
      const err = tr(
        state.prefs.language,
        'Fichier JSON invalide.',
        'Invalid JSON backup file.',
        'ملف النسخة الاحتياطية غير صالح.',
      );
      showToast(err, 'error');
      return { ok: false, error: err };
    }
  };

  const adminPublishAllNow = () => {
    const stamp = nowStamp();
    const newAlerts = computeSyncAlerts(
      state.serverSessions,
      state.localSessions,
      state.rooms,
      stamp,
    );
    setState((prev) => ({
      ...prev,
      localSessions: prev.serverSessions.map((s) => {
        const old = prev.localSessions.find((l) => l.id === s.id);
        return old ? { ...s, reminderEnabled: old.reminderEnabled } : s;
      }),
      lastSyncAt: stamp,
      alerts: [...newAlerts, ...prev.alerts],
      auditLogs: pushAudit(
        prev.auditLogs,
        'Publication globale diffusée',
        'Global schedule published',
        'نشر التحديثات لجميع الطلبة',
        `${newAlerts.length}`,
      ),
    }));
    showToast(
      tr(
        state.prefs.language,
        'Planning publié vers tous les espaces étudiants.',
        'Schedule published to all student spaces.',
        'تم نشر جميع التعديلات للطلبة فوراً.',
      ),
      'success',
    );
  };

  const resetAllData = () => {
    localStorage.removeItem(STORAGE_KEY);
    setState(loadState());
    showToast(
      tr(
        state.prefs.language,
        'Données réinitialisées.',
        'Data reset to defaults.',
        'تمت إعادة ضبط بيانات الكلية.',
      ),
      'info',
    );
  };

  const studentSessions = useMemo(() => {
    const { filiere, semestre, groupe } = state.prefs;
    return state.localSessions.filter(
      (s) => s.filiere === filiere && s.semestre === semestre && s.groupe === groupe,
    );
  }, [state.localSessions, state.prefs]);

  // Real browser Notification API + in-app reminder dispatch within reminder lead window
  useEffect(() => {
    const checkUpcomingReminders = () => {
      const now = new Date();
      const todayIdx = getTodayDayIndex(now);
      if (todayIdx < 0) return;
      const nowHour = getCurrentHourFloat(now);
      const dayKey = `${now.getFullYear()}-${now.getMonth()}-${now.getDate()}`;

      studentSessions.forEach((sess) => {
        if (!sess.reminderEnabled || sess.status === 'cancelled' || sess.dayIndex !== todayIdx) {
          return;
        }
        const deltaMins = Math.round((sess.startHour - nowHour) * 60);
        if (deltaMins < 0 || deltaMins > state.prefs.reminderMinutes) return;

        const key = `${dayKey}_${sess.id}`;
        if (firedRemindersRef.current.has(key)) return;
        firedRemindersRef.current.add(key);

        const room = state.rooms.find((r) => r.id === sess.roomId);
        const modName = getModuleLabel(sess, state.prefs.language);
        const roomName = getRoomLabel(room, state.prefs.language);
        const timeStr = formatFsoHour(sess.startHour);
        const body = `${timeStr} · ${roomName}`;

        if (
          typeof window !== 'undefined' &&
          'Notification' in window &&
          Notification.permission === 'granted'
        ) {
          try {
            new Notification(modName, { body });
          } catch {
            // ignore environments restricting constructor
          }
        }
        showToast(`${modName} — ${body}`, 'info');
      });
    };

    checkUpcomingReminders();
    const id = window.setInterval(checkUpcomingReminders, 30000);
    return () => window.clearInterval(id);
  }, [studentSessions, state.rooms, state.prefs.language, state.prefs.reminderMinutes]);

  return (
    <FsoContext.Provider
      value={{
        ...state,
        offlineMode,
        t,
        toast,
        dismissToast,
        showToast,
        studentSessions,
        pendingServerDiffs,
        isSyncing,
        completeOnboarding,
        reopenOnboarding,
        updatePrefs,
        toggleSessionReminder,
        syncNow,
        markAllAlertsRead,
        unlockAdmin,
        lockAdmin,
        ensureScopeSessions,
        adminUpdateSession,
        adminAddSession,
        adminDeleteSession,
        adminToggleCancelSession,
        adminAddRoom,
        adminUpdateRoom,
        adminDeleteRoom,
        adminPublishAnnouncement,
        adminDeleteAlert,
        adminClearAllAlerts,
        adminAddFiliere,
        adminUpdateFiliere,
        adminDeleteFiliere,
        adminAddSemestre,
        adminDeleteSemestre,
        adminAddGroupe,
        adminDeleteGroupe,
        adminDuplicateScopeSessions,
        adminClearScopeSessions,
        adminChangeAccessCode,
        adminExportBackupJson,
        adminImportBackupJson,
        adminPublishAllNow,
        resetAllData,
      }}
    >
      {children}
    </FsoContext.Provider>
  );
};

export function useFso(): FsoContextValue {
  const ctx = useContext(FsoContext);
  if (!ctx) throw new Error('useFso must be used within FsoStoreProvider');
  return ctx;
}
