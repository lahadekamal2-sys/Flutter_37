import React, { useEffect, useMemo, useRef, useState } from 'react';
import { motion } from 'motion/react';
import {
  AlertTriangle,
  Ban,
  Building2,
  CalendarClock,
  CheckCircle2,
  ClipboardList,
  Copy,
  Download,
  Eye,
  EyeOff,
  FolderTree,
  KeyRound,
  LayoutDashboard,
  Lock,
  Megaphone,
  Plus,
  RotateCcw,
  Search,
  Send,
  Trash2,
  Upload,
} from 'lucide-react';
import { useFso } from '../context/FsoContext';
import {
  FSO_AMPHI_IMAGE,
  FSO_LAB_IMAGE,
  FSO_TD_IMAGE,
} from '../data/fsoSeed';
import {
  DAYS_I18N,
  getAlertDetail,
  getAlertTitle,
  getAuditAction,
  getFiliereDeptLabel,
  getFiliereLabel,
  getModuleLabel,
  getRoomBuildingLabel,
  getRoomLabel,
  getSessionTypeLabel,
  tr,
} from '../data/i18n';
import {
  FiliereCode,
  FiliereInfo,
  FsoRoom,
  FsoSession,
  FsoSessionType,
  GroupeCode,
  SemestreCode,
} from '../types/fso';
import { formatFsoHour, hoursOverlap } from '../utils/fsoTime';
import { FsoCrestMark } from './FsoCrestMark';

const OFFICIAL_FSO_SLOTS = [8.5, 10.75, 14.5, 16.75];
type AdminTab = 'dashboard' | 'structure' | 'sessions' | 'rooms' | 'alerts';

interface AdminViewProps {
  onExit?: () => void;
}

export const AdminView: React.FC<AdminViewProps> = ({ onExit }) => {
  const {
    adminUnlocked,
    filieres,
    semestres,
    groupes,
    serverSessions,
    localSessions,
    rooms,
    alerts,
    auditLogs,
    prefs,
    t,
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
    showToast,
  } = useFso();

  const [codeInput, setCodeInput] = useState('');
  const [showPass, setShowPass] = useState(false);
  const [adminTab, setAdminTab] = useState<AdminTab>('dashboard');

  // Inline confirmation states (no window.confirm)
  const [confirmReset, setConfirmReset] = useState(false);
  const [confirmClearScope, setConfirmClearScope] = useState(false);
  const [confirmClearAlerts, setConfirmClearAlerts] = useState(false);
  const [pendingCascadeTarget, setPendingCascadeTarget] = useState<{
    kind: 'filiere' | 'semestre' | 'groupe';
    code: string;
    message: string;
  } | null>(null);

  // Scope filters in Sessions tab
  const [adminFiliere, setAdminFiliere] = useState<'ALL' | FiliereCode>(prefs.filiere);
  const [adminSemestre, setAdminSemestre] = useState<'ALL' | SemestreCode>(prefs.semestre);
  const [adminGroupe, setAdminGroupe] = useState<'ALL' | GroupeCode>(prefs.groupe);
  const [sessionQuery, setSessionQuery] = useState('');

  // Session Add / Edit state
  const [editingSession, setEditingSession] = useState<FsoSession | null>(null);
  const [addingOpen, setAddingOpen] = useState(false);
  const [newFiliere, setNewFiliere] = useState<FiliereCode>(prefs.filiere);
  const [newSemestre, setNewSemestre] = useState<SemestreCode>(prefs.semestre);
  const [newGroupe, setNewGroupe] = useState<GroupeCode>(prefs.groupe);
  const [newCode, setNewCode] = useState('');
  const [newModuleFr, setNewModuleFr] = useState('');
  const [newModuleEn, setNewModuleEn] = useState('');
  const [newModuleAr, setNewModuleAr] = useState('');
  const [newTeacher, setNewTeacher] = useState('');
  const [newType, setNewType] = useState<FsoSessionType>('TD');
  const [newRoomId, setNewRoomId] = useState(rooms[0]?.id ?? 'amphi_a');
  const [newDayIndex, setNewDayIndex] = useState(0);
  const [newStartHour, setNewStartHour] = useState(14.5);
  const [conflictMsg, setConflictMsg] = useState<string | null>(null);

  // Structure Tab: Filières CRUD
  const [filiereFormOpen, setFiliereFormOpen] = useState(false);
  const [editingFiliereCode, setEditingFiliereCode] = useState<string | null>(null);
  const [filCodeInput, setFilCodeInput] = useState('');
  const [filNameFr, setFilNameFr] = useState('');
  const [filNameEn, setFilNameEn] = useState('');
  const [filNameAr, setFilNameAr] = useState('');
  const [filDeptFr, setFilDeptFr] = useState('');
  const [filDeptEn, setFilDeptEn] = useState('');
  const [filDeptAr, setFilDeptAr] = useState('');

  // Structure Tab: Semestres & Groupes quick add
  const [newSemInput, setNewSemInput] = useState('');
  const [newGrpInput, setNewGrpInput] = useState('');

  // Structure Tab: Scope cloning tool
  const [cloneFromFil, setCloneFromFil] = useState<string>(filieres[0]?.code ?? 'SMI');
  const [cloneFromSem, setCloneFromSem] = useState<string>(semestres[4] ?? semestres[0] ?? 'S5');
  const [cloneFromGrp, setCloneFromGrp] = useState<string>(groupes[0] ?? 'G1');
  const [cloneToFil, setCloneToFil] = useState<string>(filieres[0]?.code ?? 'SMI');
  const [cloneToSem, setCloneToSem] = useState<string>(semestres[4] ?? semestres[0] ?? 'S5');
  const [cloneToGrp, setCloneToGrp] = useState<string>(groupes[1] ?? groupes[0] ?? 'G2');

  // Room Add / Edit state
  const [roomFormOpen, setRoomFormOpen] = useState(false);
  const [editingRoom, setEditingRoom] = useState<FsoRoom | null>(null);
  const [roomNameFr, setRoomNameFr] = useState('');
  const [roomNameEn, setRoomNameEn] = useState('');
  const [roomNameAr, setRoomNameAr] = useState('');
  const [roomBuildingFr, setRoomBuildingFr] = useState('');
  const [roomBuildingEn, setRoomBuildingEn] = useState('');
  const [roomBuildingAr, setRoomBuildingAr] = useState('');
  const [roomCategory, setRoomCategory] = useState<'amphi' | 'td' | 'labo'>('td');
  const [roomCapacity, setRoomCapacity] = useState(40);
  const [roomMapX, setRoomMapX] = useState(52);
  const [roomMapY, setRoomMapY] = useState(42);

  // Announcement & System state
  const [annTitleFr, setAnnTitleFr] = useState('');
  const [annTitleEn, setAnnTitleEn] = useState('');
  const [annTitleAr, setAnnTitleAr] = useState('');
  const [annDetailFr, setAnnDetailFr] = useState('');
  const [annDetailEn, setAnnDetailEn] = useState('');
  const [annDetailAr, setAnnDetailAr] = useState('');
  const [newAdminCode, setNewAdminCode] = useState('');
  const fileInputRef = useRef<HTMLInputElement>(null);

  useEffect(() => {
    if (adminFiliere !== 'ALL' && !filieres.some((f) => f.code === adminFiliere)) {
      setAdminFiliere('ALL');
    }
    if (!filieres.some((f) => f.code === newFiliere) && filieres[0]) {
      setNewFiliere(filieres[0].code);
    }
    if (!filieres.some((f) => f.code === cloneFromFil) && filieres[0]) {
      setCloneFromFil(filieres[0].code);
    }
    if (!filieres.some((f) => f.code === cloneToFil) && filieres[0]) {
      setCloneToFil(filieres[0].code);
    }
  }, [filieres, adminFiliere, newFiliere, cloneFromFil, cloneToFil]);

  useEffect(() => {
    if (adminSemestre !== 'ALL' && !semestres.includes(adminSemestre)) {
      setAdminSemestre('ALL');
    }
    if (!semestres.includes(newSemestre) && semestres[0]) {
      setNewSemestre(semestres[0]);
    }
    if (!semestres.includes(cloneFromSem) && semestres[0]) {
      setCloneFromSem(semestres[0]);
    }
    if (!semestres.includes(cloneToSem) && semestres[0]) {
      setCloneToSem(semestres[0]);
    }
  }, [semestres, adminSemestre, newSemestre, cloneFromSem, cloneToSem]);

  useEffect(() => {
    if (adminGroupe !== 'ALL' && !groupes.includes(adminGroupe)) {
      setAdminGroupe('ALL');
    }
    if (!groupes.includes(newGroupe) && groupes[0]) {
      setNewGroupe(groupes[0]);
    }
    if (!groupes.includes(cloneFromGrp) && groupes[0]) {
      setCloneFromGrp(groupes[0]);
    }
    if (!groupes.includes(cloneToGrp) && groupes[0]) {
      setCloneToGrp(groupes[0]);
    }
  }, [groupes, adminGroupe, newGroupe, cloneFromGrp, cloneToGrp]);

  useEffect(() => {
    if (
      adminUnlocked &&
      adminFiliere !== 'ALL' &&
      adminSemestre !== 'ALL' &&
      adminGroupe !== 'ALL'
    ) {
      ensureScopeSessions(adminFiliere, adminSemestre, adminGroupe);
    }
  }, [adminUnlocked, adminFiliere, adminSemestre, adminGroupe]);

  const lang = prefs.language;
  const dayNames = DAYS_I18N[lang];

  // Free rooms helper for Create / Edit Session forms
  const getFreeRoomsForSlot = (dayIdx: number, startHr: number, excludeSessionId?: string) => {
    return rooms.filter(
      (r) =>
        !serverSessions.some(
          (s) =>
            s.id !== excludeSessionId &&
            s.status !== 'cancelled' &&
            s.dayIndex === dayIdx &&
            s.roomId === r.id &&
            hoursOverlap(startHr, startHr + 2, s.startHour, s.endHour),
        ),
    );
  };

  // Aggregate metrics for Dashboard
  const stats = useMemo(() => {
    const active = serverSessions.filter((s) => s.status !== 'cancelled');
    const cancelled = serverSessions.filter((s) => s.status === 'cancelled');
    const roomChanged = serverSessions.filter((s) => s.status === 'room_changed');
    const coursCount = active.filter((s) => s.type === 'Cours').length;
    const tdCount = active.filter((s) => s.type === 'TD').length;
    const tpCount = active.filter((s) => s.type === 'TP').length;

    const totalWeeklyHours = active.reduce((acc, s) => acc + (s.endHour - s.startHour), 0);
    const capacityHours = Math.max(1, rooms.length * 24);
    const occupancyPct = Math.min(100, Math.round((totalWeeklyHours / capacityHours) * 100));

    let unpublished = 0;
    serverSessions.forEach((srv) => {
      const loc = localSessions.find((l) => l.id === srv.id);
      if (
        !loc ||
        loc.roomId !== srv.roomId ||
        loc.dayIndex !== srv.dayIndex ||
        loc.startHour !== srv.startHour ||
        loc.status !== srv.status ||
        loc.teacher !== srv.teacher ||
        loc.moduleFr !== srv.moduleFr
      ) {
        unpublished++;
      }
    });
    localSessions.forEach((loc) => {
      if (!serverSessions.some((s) => s.id === loc.id)) unpublished++;
    });

    const roomUsage = rooms.map((room) => {
      const hoursUsed = active
        .filter((s) => s.roomId === room.id)
        .reduce((acc, s) => acc + (s.endHour - s.startHour), 0);
      const pct = Math.min(100, Math.round((hoursUsed / 24) * 100));
      return { room, hoursUsed, pct };
    });

    const filiereCoverage = filieres.map((f) => {
      const count = active.filter((s) => s.filiere === f.code).length;
      const grpSet = new Set(active.filter((s) => s.filiere === f.code).map((s) => s.groupe));
      return { filiere: f, count, groupsCount: grpSet.size };
    });

    return {
      activeCount: active.length,
      cancelledCount: cancelled.length,
      roomChangedCount: roomChanged.length,
      coursCount,
      tdCount,
      tpCount,
      totalWeeklyHours,
      occupancyPct,
      unpublished,
      roomUsage,
      filiereCoverage,
    };
  }, [serverSessions, localSessions, rooms, filieres]);

  const filteredSessions = useMemo(() => {
    const q = sessionQuery.trim().toLowerCase();
    return serverSessions
      .filter((s) => {
        if (adminFiliere !== 'ALL' && s.filiere !== adminFiliere) return false;
        if (adminSemestre !== 'ALL' && s.semestre !== adminSemestre) return false;
        if (adminGroupe !== 'ALL' && s.groupe !== adminGroupe) return false;
        if (!q) return true;
        const rm = rooms.find((r) => r.id === s.roomId);
        return [
          s.moduleFr,
          s.moduleEn ?? '',
          s.moduleAr,
          s.moduleCode,
          s.teacher,
          s.filiere,
          s.semestre,
          s.groupe,
          rm?.name ?? '',
          rm?.nameEn ?? '',
          rm?.nameAr ?? '',
        ]
          .join(' ')
          .toLowerCase()
          .includes(q);
      })
      .sort((a, b) => a.dayIndex - b.dayIndex || a.startHour - b.startHour);
  }, [serverSessions, adminFiliere, adminSemestre, adminGroupe, sessionQuery, rooms]);

  if (!adminUnlocked) {
    return (
      <motion.div
        initial={{ opacity: 0, y: 10 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.2, ease: [0.16, 1, 0.3, 1] }}
        className="max-w-md mx-auto bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-6 space-y-5 mt-8"
      >
        <div className="flex items-center gap-3.5">
          <FsoCrestMark size="lg" />
          <div>
            <p className="text-[11px] font-medium text-[#64748B] dark:text-[#94A3B8]">
              {t.facultySubtitle}
            </p>
            <h1 className="font-display font-bold text-lg tracking-tight text-[#0F172A] dark:text-white">
              {t.adminTitle}
            </h1>
            <p className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5">{t.adminCodeHint}</p>
          </div>
        </div>

        <form
          onSubmit={(e) => {
            e.preventDefault();
            if (unlockAdmin(codeInput)) {
              setCodeInput('');
            }
          }}
          className="space-y-3"
        >
          <div className="relative">
            <input
              type={showPass ? 'text' : 'password'}
              value={codeInput}
              onChange={(e) => setCodeInput(e.target.value)}
              placeholder={t.adminCodePlaceholder}
              autoComplete="current-password"
              className="w-full min-h-[44px] ps-3.5 pe-11 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-sm font-mono focus:outline-none focus:border-[#1A73E8]"
            />
            <button
              type="button"
              onClick={() => setShowPass((v) => !v)}
              aria-label={
                showPass
                  ? tr(lang, 'Masquer le code', 'Hide code', 'إخفاء الرمز')
                  : tr(lang, 'Afficher le code', 'Show code', 'إظهار الرمز')
              }
              className="absolute end-1.5 top-1/2 -translate-y-1/2 min-h-[36px] min-w-[36px] rounded-lg flex items-center justify-center text-[#64748B] hover:text-[#0F172A] dark:hover:text-white transition-colors"
            >
              {showPass ? <EyeOff className="w-4 h-4" /> : <Eye className="w-4 h-4" />}
            </button>
          </div>

          <button
            type="submit"
            className="w-full min-h-[44px] rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold transition-colors whitespace-nowrap"
          >
            {t.adminUnlock}
          </button>

          {onExit && (
            <button
              type="button"
              onClick={onExit}
              className="w-full min-h-[40px] rounded-xl border border-black/[0.08] dark:border-white/[0.08] text-xs font-medium text-[#64748B] dark:text-[#94A3B8] hover:text-[#0F172A] dark:hover:text-white transition-colors"
            >
              {tr(lang, 'Retour', 'Back', 'رجوع')}
            </button>
          )}
        </form>
      </motion.div>
    );
  }

  const handleSaveEdit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!editingSession) return;
    const res = adminUpdateSession(editingSession);
    if (!res.ok) {
      setConflictMsg(res.error ?? t.adminConflictError);
    } else {
      setConflictMsg(null);
      setEditingSession(null);
    }
  };

  const handleAddSession = (e: React.FormEvent) => {
    e.preventDefault();
    if (!newModuleFr.trim()) return;
    const res = adminAddSession({
      filiere: newFiliere,
      semestre: newSemestre,
      groupe: newGroupe,
      moduleCode: newCode.trim() || `${newFiliere}-${newSemestre}`,
      moduleFr: newModuleFr.trim(),
      moduleEn: newModuleEn.trim() || newModuleFr.trim(),
      moduleAr: newModuleAr.trim() || newModuleFr.trim(),
      type: newType,
      teacher: newTeacher.trim() || tr(lang, 'Enseignant FSO', 'FSO Instructor', 'أستاذ بكلية العلوم'),
      roomId: newRoomId,
      dayIndex: newDayIndex,
      startHour: newStartHour,
      endHour: newStartHour + 2,
      status: 'active',
      reminderEnabled: true,
    });
    if (!res.ok) {
      setConflictMsg(res.error ?? t.adminConflictError);
    } else {
      setConflictMsg(null);
      setNewCode('');
      setNewModuleFr('');
      setNewModuleEn('');
      setNewModuleAr('');
      setNewTeacher('');
      setAddingOpen(false);
    }
  };

  // Structure handlers
  const openFiliereCreate = () => {
    setEditingFiliereCode(null);
    setFilCodeInput('');
    setFilNameFr('');
    setFilNameEn('');
    setFilNameAr('');
    setFilDeptFr('');
    setFilDeptEn('');
    setFilDeptAr('');
    setFiliereFormOpen(true);
  };

  const openFiliereEdit = (f: FiliereInfo) => {
    setEditingFiliereCode(f.code);
    setFilCodeInput(f.code);
    setFilNameFr(f.nameFr);
    setFilNameEn(f.nameEn);
    setFilNameAr(f.nameAr);
    setFilDeptFr(f.departmentFr);
    setFilDeptEn(f.departmentEn);
    setFilDeptAr(f.departmentAr);
    setFiliereFormOpen(true);
  };

  const handleSaveFiliere = (e: React.FormEvent) => {
    e.preventDefault();
    if (editingFiliereCode) {
      const res = adminUpdateFiliere(editingFiliereCode, {
        nameFr: filNameFr,
        nameEn: filNameEn,
        nameAr: filNameAr,
        departmentFr: filDeptFr,
        departmentEn: filDeptEn,
        departmentAr: filDeptAr,
      });
      if (res.ok) {
        setFiliereFormOpen(false);
        setEditingFiliereCode(null);
      }
    } else {
      const res = adminAddFiliere({
        code: filCodeInput,
        nameFr: filNameFr,
        nameEn: filNameEn || filNameFr,
        nameAr: filNameAr || filNameFr,
        departmentFr: filDeptFr || 'Département des Sciences',
        departmentEn: filDeptEn || filDeptFr || 'Science Department',
        departmentAr: filDeptAr || 'شعبة العلوم',
      });
      if (res.ok) {
        setFiliereFormOpen(false);
      }
    }
  };

  const handleRequestDeleteStructure = (
    kind: 'filiere' | 'semestre' | 'groupe',
    code: string,
  ) => {
    const res =
      kind === 'filiere'
        ? adminDeleteFiliere(code, false)
        : kind === 'semestre'
        ? adminDeleteSemestre(code, false)
        : adminDeleteGroupe(code, false);

    if (!res.ok && res.error) {
      setPendingCascadeTarget({ kind, code, message: res.error });
    } else {
      setPendingCascadeTarget(null);
    }
  };

  const handleConfirmCascadeDelete = () => {
    if (!pendingCascadeTarget) return;
    const { kind, code } = pendingCascadeTarget;
    if (kind === 'filiere') adminDeleteFiliere(code, true);
    else if (kind === 'semestre') adminDeleteSemestre(code, true);
    else adminDeleteGroupe(code, true);
    setPendingCascadeTarget(null);
  };

  const openRoomCreate = () => {
    setEditingRoom(null);
    setRoomNameFr('');
    setRoomNameEn('');
    setRoomNameAr('');
    setRoomBuildingFr('');
    setRoomBuildingEn('');
    setRoomBuildingAr('');
    setRoomCategory('td');
    setRoomCapacity(40);
    setRoomMapX(52);
    setRoomMapY(42);
    setRoomFormOpen(true);
  };

  const openRoomEdit = (room: FsoRoom) => {
    setEditingRoom(room);
    setRoomNameFr(room.name);
    setRoomNameEn(room.nameEn ?? '');
    setRoomNameAr(room.nameAr);
    setRoomBuildingFr(room.building);
    setRoomBuildingEn(room.buildingEn ?? '');
    setRoomBuildingAr(room.buildingAr);
    setRoomCategory(room.category);
    setRoomCapacity(room.capacity);
    setRoomMapX(room.mapX);
    setRoomMapY(room.mapY);
    setRoomFormOpen(true);
  };

  const handleSaveRoom = (e: React.FormEvent) => {
    e.preventDefault();
    if (!roomNameFr.trim()) return;
    const imageUrl =
      roomCategory === 'amphi'
        ? FSO_AMPHI_IMAGE
        : roomCategory === 'labo'
        ? FSO_LAB_IMAGE
        : FSO_TD_IMAGE;

    const clampedX = Math.min(92, Math.max(8, Number(roomMapX) || 50));
    const clampedY = Math.min(90, Math.max(10, Number(roomMapY) || 45));

    if (editingRoom) {
      adminUpdateRoom({
        ...editingRoom,
        name: roomNameFr.trim(),
        nameEn: roomNameEn.trim() || roomNameFr.trim(),
        nameAr: roomNameAr.trim() || roomNameFr.trim(),
        building: roomBuildingFr.trim() || 'Campus FSO',
        buildingEn: roomBuildingEn.trim() || roomBuildingFr.trim() || 'FSO Campus',
        buildingAr: roomBuildingAr.trim() || 'كلية العلوم وجدة',
        category: roomCategory,
        capacity: Math.max(10, Number(roomCapacity) || 30),
        imageUrl,
        mapX: clampedX,
        mapY: clampedY,
      });
    } else {
      adminAddRoom({
        name: roomNameFr.trim(),
        nameEn: roomNameEn.trim() || roomNameFr.trim(),
        nameAr: roomNameAr.trim() || roomNameFr.trim(),
        building: roomBuildingFr.trim() || 'Campus FSO',
        buildingEn: roomBuildingEn.trim() || roomBuildingFr.trim() || 'FSO Campus',
        buildingAr: roomBuildingAr.trim() || 'كلية العلوم وجدة',
        category: roomCategory,
        capacity: Math.max(10, Number(roomCapacity) || 30),
        imageUrl,
        mapX: clampedX,
        mapY: clampedY,
      });
    }
    setRoomFormOpen(false);
    setEditingRoom(null);
  };

  const handlePublishAnnouncement = (e: React.FormEvent) => {
    e.preventDefault();
    if (!annTitleFr.trim() || !annDetailFr.trim()) return;
    adminPublishAnnouncement({
      titleFr: annTitleFr.trim(),
      titleEn: annTitleEn.trim() || annTitleFr.trim(),
      titleAr: annTitleAr.trim() || annTitleFr.trim(),
      detailFr: annDetailFr.trim(),
      detailEn: annDetailEn.trim() || annDetailFr.trim(),
      detailAr: annDetailAr.trim() || annDetailFr.trim(),
    });
    setAnnTitleFr('');
    setAnnTitleEn('');
    setAnnTitleAr('');
    setAnnDetailFr('');
    setAnnDetailEn('');
    setAnnDetailAr('');
  };

  const handleDownloadBackup = () => {
    const json = adminExportBackupJson();
    const blob = new Blob([json], { type: 'application/json;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `fso-oujda-backup-${new Date().toISOString().slice(0, 10)}.json`;
    document.body.appendChild(a);
    a.click();
    document.body.removeChild(a);
    URL.revokeObjectURL(url);
    showToast(
      tr(lang, 'Sauvegarde exportée.', 'Backup exported.', 'تم تصدير النسخة الاحتياطية.'),
      'success',
    );
  };

  const handleImportFile = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    const reader = new FileReader();
    reader.onload = () => {
      if (typeof reader.result === 'string') {
        adminImportBackupJson(reader.result);
      }
    };
    reader.readAsText(file);
    e.target.value = '';
  };

  const tabs: { id: AdminTab; label: string; icon: React.ComponentType<{ className?: string }> }[] = [
    {
      id: 'dashboard',
      label: tr(lang, 'Vue globale', 'Overview', 'نظرة عامة'),
      icon: LayoutDashboard,
    },
    {
      id: 'structure',
      label: tr(lang, 'Filières & Groupes', 'Programs & Groups', 'المسالك والأفواج'),
      icon: FolderTree,
    },
    {
      id: 'sessions',
      label: tr(lang, 'Séances', 'Sessions', 'الحصص'),
      icon: CalendarClock,
    },
    {
      id: 'rooms',
      label: tr(lang, 'Locaux', 'Rooms', 'القاعات'),
      icon: Building2,
    },
    {
      id: 'alerts',
      label: tr(lang, 'Annonces & Système', 'Notices & System', 'الإعلانات والنظام'),
      icon: Megaphone,
    },
  ];

  const freeRoomsAdd = getFreeRoomsForSlot(newDayIndex, newStartHour);
  const freeRoomsEdit = editingSession
    ? getFreeRoomsForSlot(editingSession.dayIndex, editingSession.startHour, editingSession.id)
    : [];

  const exactScopeSelected =
    adminFiliere !== 'ALL' && adminSemestre !== 'ALL' && adminGroupe !== 'ALL';

  return (
    <div className="space-y-6">
      {/* Executive Command Header */}
      <div className="space-y-3.5">
        <div className="flex flex-col md:flex-row md:items-end justify-between gap-3">
          <div>
            <p className="text-[11px] font-medium text-[#64748B] dark:text-[#94A3B8]">
              {t.facultySubtitle}
            </p>
            <h1 className="font-display font-bold text-[26px] tracking-tight text-[#0F172A] dark:text-white leading-tight mt-0.5">
              {t.adminTitle}
            </h1>
            <p className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-1 font-mono tabular-nums">
              {tr(
                lang,
                `${filieres.length} filières · ${semestres.length} semestres · ${groupes.length} groupes · ${stats.activeCount} séances`,
                `${filieres.length} programs · ${semestres.length} semesters · ${groupes.length} groups · ${stats.activeCount} sessions`,
                `${filieres.length} مسالك · ${semestres.length} فصول · ${groupes.length} أفواج · ${stats.activeCount} حصة`,
              )}
            </p>
          </div>

          <div className="flex items-center gap-2 flex-wrap">
            <button
              type="button"
              onClick={adminPublishAllNow}
              className="min-h-[38px] px-4 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center gap-1.5 transition-colors whitespace-nowrap shrink-0"
            >
              <Send className="w-3.5 h-3.5" />
              <span className="tabular-nums">
                {tr(lang, 'Publier aux étudiants', 'Publish updates', 'نشر للطلبة')}
                {stats.unpublished > 0 ? ` (${stats.unpublished})` : ''}
              </span>
            </button>

            <button
              type="button"
              onClick={lockAdmin}
              className="min-h-[38px] px-3.5 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-medium inline-flex items-center gap-1.5 text-[#475569] dark:text-[#CBD5E1] hover:border-black/[0.18] dark:hover:border-white/[0.18] transition-colors whitespace-nowrap shrink-0"
            >
              <Lock className="w-3.5 h-3.5" />
              <span>{tr(lang, 'Verrouiller', 'Lock', 'قفل')}</span>
            </button>
          </div>
        </div>

        {/* Clean Single-Line Segmented Workspace Bar */}
        <div className="flex items-center gap-1 p-1 rounded-xl bg-[#E8ECF2] dark:bg-[#161B26] border border-black/[0.04] dark:border-white/[0.05] overflow-x-auto">
          {tabs.map((tb) => {
            const Icon = tb.icon;
            const active = adminTab === tb.id;
            return (
              <button
                key={tb.id}
                type="button"
                onClick={() => setAdminTab(tb.id)}
                className={`relative min-h-[36px] px-3 sm:px-3.5 rounded-lg text-xs inline-flex items-center justify-center gap-1.5 transition-colors whitespace-nowrap shrink-0 flex-1 ${
                  active
                    ? 'text-[#0F172A] dark:text-white font-semibold'
                    : 'text-[#64748B] dark:text-[#94A3B8] hover:text-[#0F172A] dark:hover:text-white font-medium'
                }`}
              >
                {active && (
                  <motion.div
                    layoutId="adminTabPill"
                    transition={{ type: 'spring', stiffness: 500, damping: 38 }}
                    className="absolute inset-0 rounded-lg bg-white dark:bg-[#252C3B] shadow-2xs"
                  />
                )}
                <Icon className="relative w-3.5 h-3.5 shrink-0" />
                <span className="relative">{tb.label}</span>
              </button>
            );
          })}
        </div>
      </div>

      {/* TAB 1: DASHBOARD */}
      {adminTab === 'dashboard' && (
        <div className="space-y-5">
          {/* Unified 4-KPI Strip */}
          <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl grid grid-cols-2 lg:grid-cols-4 overflow-hidden">
            <div className="p-4 border-b lg:border-b-0 border-e border-black/[0.05] dark:border-white/[0.06]">
              <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                {tr(lang, 'Séances actives', 'Active sessions', 'الحصص النشطة')}
              </div>
              <div className="font-display font-bold text-2xl tabular-nums mt-1 text-[#1A73E8] dark:text-[#60A5FA]">
                {stats.activeCount}
              </div>
              <div className="text-[11px] font-mono text-[#64748B] mt-0.5 tabular-nums">
                {stats.totalWeeklyHours}h / {tr(lang, 'semaine', 'week', 'أسبوع')}
              </div>
            </div>

            <div className="p-4 border-b lg:border-b-0 lg:border-e border-black/[0.05] dark:border-white/[0.06]">
              <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                {tr(lang, 'Occupation locaux', 'Room occupancy', 'نسبة استغلال القاعات')}
              </div>
              <div className="font-display font-bold text-2xl tabular-nums mt-1 text-[#0F766E] dark:text-[#5EEAD4]">
                {stats.occupancyPct}%
              </div>
              <div className="text-[11px] text-[#64748B] mt-0.5 tabular-nums">
                {rooms.length} {tr(lang, 'salles & amphis', 'rooms & halls', 'قاعة ومدرج')}
              </div>
            </div>

            <div className="p-4 border-e border-black/[0.05] dark:border-white/[0.06]">
              <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                {tr(lang, 'Structure FSO', 'Academic structure', 'الهيكلة الدراسية')}
              </div>
              <div className="font-display font-bold text-2xl tabular-nums mt-1 text-[#0F172A] dark:text-white">
                {filieres.length}
              </div>
              <div className="text-[11px] text-[#64748B] mt-0.5 tabular-nums">
                {semestres.length} {tr(lang, 'sem.', 'sem.', 'فصول')} · {groupes.length}{' '}
                {tr(lang, 'groupes', 'groups', 'أفواج')}
              </div>
            </div>

            <div className="p-4">
              <div className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                {tr(lang, 'À publier', 'Pending publish', 'في انتظار النشر')}
              </div>
              <div
                className={`font-display font-bold text-2xl tabular-nums mt-1 ${
                  stats.unpublished > 0 ? 'text-[#B45309] dark:text-[#FCD34D]' : ''
                }`}
              >
                {stats.unpublished}
              </div>
              <div className="text-[11px] text-[#64748B] mt-0.5 tabular-nums">
                {stats.roomChangedCount + stats.cancelledCount}{' '}
                {tr(lang, 'modifiées / annulées', 'updated / cancelled', 'معدّلة / ملغاة')}
              </div>
            </div>
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            {/* Occupancy by Room */}
            <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-5 space-y-3.5">
              <div className="flex items-center justify-between gap-2">
                <h2 className="font-display font-semibold text-sm text-[#0F172A] dark:text-white">
                  {tr(lang, 'Taux d’occupation par local', 'Occupancy by room', 'استغلال القاعات والمدرجات')}
                </h2>
                <span className="text-[11px] font-mono text-[#64748B] tabular-nums shrink-0">
                  {stats.coursCount} {t.typeCours} · {stats.tdCount} {t.typeTD} · {stats.tpCount}{' '}
                  {t.typeTP}
                </span>
              </div>

              <div className="space-y-2.5 max-h-72 overflow-y-auto pe-1">
                {stats.roomUsage.map(({ room, hoursUsed, pct }) => (
                  <div key={room.id} className="space-y-1">
                    <div className="flex items-center justify-between text-xs gap-2">
                      <span className="font-medium truncate">{getRoomLabel(room, lang)}</span>
                      <span className="font-mono tabular-nums text-[#64748B] shrink-0">
                        {hoursUsed}h ({pct}%)
                      </span>
                    </div>
                    <div className="h-1.5 rounded-full bg-[#E8ECF2] dark:bg-[#161B26] overflow-hidden">
                      <div
                        className="h-full rounded-full bg-[#1A73E8] transition-all"
                        style={{ width: `${pct}%` }}
                      />
                    </div>
                  </div>
                ))}
              </div>
            </div>

            {/* Audit Log */}
            <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-5 space-y-3">
              <div className="flex items-center gap-2">
                <ClipboardList className="w-4 h-4 text-[#64748B]" />
                <h2 className="font-display font-semibold text-sm text-[#0F172A] dark:text-white">
                  {tr(lang, 'Journal des opérations', 'Activity log', 'سجل العمليات الإدارية')}
                </h2>
              </div>

              <div className="divide-y divide-black/[0.05] dark:divide-white/[0.06] max-h-72 overflow-y-auto">
                {auditLogs.map((log) => (
                  <div key={log.id} className="py-2.5 flex items-center justify-between gap-2 text-xs">
                    <div className="min-w-0">
                      <div className="font-semibold truncate">{getAuditAction(log, lang)}</div>
                      <div className="text-[#64748B] dark:text-[#94A3B8] truncate">{log.target}</div>
                    </div>
                    <span className="font-mono tabular-nums text-[11px] text-[#64748B] shrink-0">
                      {log.timestamp}
                    </span>
                  </div>
                ))}
              </div>
            </div>
          </div>

          {/* Coverage by Program Table */}
          <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl overflow-hidden">
            <div className="px-5 py-3.5 border-b border-black/[0.05] dark:border-white/[0.06] flex items-center justify-between gap-2">
              <h2 className="font-display font-semibold text-sm text-[#0F172A] dark:text-white">
                {tr(lang, 'Couverture par filière', 'Coverage by program', 'تغطية المسالك الدراسية')}
              </h2>
              <button
                type="button"
                onClick={() => setAdminTab('structure')}
                className="text-xs font-medium text-[#1A73E8] dark:text-[#60A5FA] hover:underline whitespace-nowrap"
              >
                {tr(lang, 'Gérer la structure', 'Manage structure', 'إدارة الهيكلة')}
              </button>
            </div>
            <div className="divide-y divide-black/[0.05] dark:divide-white/[0.06]">
              {stats.filiereCoverage.map(({ filiere, count, groupsCount }) => (
                <div
                  key={filiere.code}
                  className="px-5 py-3 flex items-center justify-between gap-3 text-xs"
                >
                  <div className="min-w-0">
                    <div className="flex items-center gap-2">
                      <span className="font-display font-bold text-[#1A73E8] dark:text-[#60A5FA]">
                        {filiere.code}
                      </span>
                      <span className="text-[#94A3B8]" aria-hidden="true">
                        ·
                      </span>
                      <span className="font-medium text-[#0F172A] dark:text-white truncate">
                        {getFiliereLabel(filiere, lang)}
                      </span>
                    </div>
                    <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] truncate mt-0.5">
                      {getFiliereDeptLabel(filiere, lang)}
                    </div>
                  </div>
                  <div className="font-mono tabular-nums text-[#475569] dark:text-[#CBD5E1] shrink-0 text-end">
                    {count} {tr(lang, 'séances', 'sessions', 'حصة')} · {groupsCount}{' '}
                    {tr(lang, 'gr.', 'grp.', 'أفواج')}
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>
      )}

      {/* TAB 2: ACADEMIC STRUCTURE (FILIÈRES, SEMESTRES, GROUPES + CLONER) */}
      {adminTab === 'structure' && (
        <div className="space-y-5">
          {pendingCascadeTarget && (
            <div className="rounded-2xl bg-[#FEF2F2] dark:bg-[#450A0A]/45 border border-[#FECACA] dark:border-[#991B1B] p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
              <div className="flex items-start gap-2.5 text-xs text-[#991B1B] dark:text-[#FCA5A5]">
                <AlertTriangle className="w-4 h-4 shrink-0 mt-0.5" />
                <div>
                  <div className="font-semibold">{pendingCascadeTarget.message}</div>
                  <div className="opacity-85 mt-0.5">
                    {tr(
                      lang,
                      'Cette action supprimera également les séances associées à cet élément.',
                      'This will also delete all sessions assigned to this item.',
                      'سيؤدي هذا الإجراء إلى حذف جميع الحصص المرتبطة بهذا العنصر.',
                    )}
                  </div>
                </div>
              </div>
              <div className="flex items-center gap-2 shrink-0">
                <button
                  type="button"
                  onClick={() => setPendingCascadeTarget(null)}
                  className="min-h-[36px] px-3 rounded-lg bg-white dark:bg-[#11151D] border border-black/10 dark:border-white/10 text-xs font-medium"
                >
                  {tr(lang, 'Annuler', 'Cancel', 'إلغاء')}
                </button>
                <button
                  type="button"
                  onClick={handleConfirmCascadeDelete}
                  className="min-h-[36px] px-3.5 rounded-lg bg-[#DC2626] hover:bg-[#B91C1C] text-white text-xs font-semibold whitespace-nowrap"
                >
                  {tr(lang, 'Confirmer la suppression', 'Confirm removal', 'تأكيد الحذف')}
                </button>
              </div>
            </div>
          )}

          {/* Section 1: Filières Manager */}
          <div className="space-y-3">
            <div className="flex items-center justify-between gap-3">
              <div>
                <h2 className="font-display font-semibold text-base text-[#0F172A] dark:text-white">
                  {tr(lang, 'Filières & parcours', 'Programs & tracks', 'المسالك والتخصصات')}
                </h2>
                <p className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                  {tr(
                    lang,
                    'Les filières ajoutées apparaissent immédiatement sur l’écran d’accueil étudiant.',
                    'Added programs immediately appear on the student welcome screen.',
                    'المسالك المضافة تظهر فوراً في شاشة اختيار الطلبة.',
                  )}
                </p>
              </div>
              <button
                type="button"
                onClick={openFiliereCreate}
                className="min-h-[38px] px-4 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center gap-1.5 whitespace-nowrap shrink-0"
              >
                <Plus className="w-4 h-4" />
                <span>{tr(lang, 'Nouvelle filière', 'New program', 'إضافة مسلك')}</span>
              </button>
            </div>

            {filiereFormOpen && (
              <motion.form
                initial={{ opacity: 0, y: -6 }}
                animate={{ opacity: 1, y: 0 }}
                onSubmit={handleSaveFiliere}
                className="bg-white dark:bg-[#11151D] border border-[#1A73E8] rounded-2xl p-5 space-y-3"
              >
                <div className="flex items-center justify-between">
                  <h3 className="font-display font-semibold text-sm">
                    {editingFiliereCode
                      ? `${tr(lang, 'Modifier la filière', 'Edit program', 'تعديل المسلك')} · ${editingFiliereCode}`
                      : tr(lang, 'Créer une filière', 'Create a program', 'إضافة مسلك جديد')}
                  </h3>
                  <button
                    type="button"
                    onClick={() => {
                      setFiliereFormOpen(false);
                      setEditingFiliereCode(null);
                    }}
                    className="text-xs text-[#64748B] hover:underline"
                  >
                    {tr(lang, 'Annuler', 'Cancel', 'إلغاء')}
                  </button>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3">
                  <input
                    type="text"
                    required
                    disabled={Boolean(editingFiliereCode)}
                    value={filCodeInput}
                    onChange={(e) => setFilCodeInput(e.target.value.toUpperCase())}
                    placeholder={tr(lang, 'Code (ex. IA, MIP)', 'Code (e.g. IA, MIP)', 'الرمز (مثال IA)')}
                    className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono disabled:opacity-60"
                  />
                  <input
                    type="text"
                    required
                    value={filNameFr}
                    onChange={(e) => setFilNameFr(e.target.value)}
                    placeholder={tr(
                      lang,
                      'Intitulé complet (FR)',
                      'Program title (FR)',
                      'اسم المسلك (بالفرنسية)',
                    )}
                    className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                  />
                  <input
                    type="text"
                    value={filNameEn}
                    onChange={(e) => setFilNameEn(e.target.value)}
                    placeholder={tr(
                      lang,
                      'Intitulé EN (optionnel)',
                      'Program title (EN)',
                      'الاسم بالإنجليزية (اختياري)',
                    )}
                    className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                  />
                  <input
                    type="text"
                    value={filNameAr}
                    onChange={(e) => setFilNameAr(e.target.value)}
                    placeholder={tr(
                      lang,
                      'Intitulé AR (optionnel)',
                      'Arabic title (optional)',
                      'اسم المسلك بالعربية',
                    )}
                    className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                  />
                  <input
                    type="text"
                    value={filDeptFr}
                    onChange={(e) => setFilDeptFr(e.target.value)}
                    placeholder={tr(
                      lang,
                      'Département (ex. Département d’Informatique)',
                      'Department (FR)',
                      'الشعبة (بالفرنسية)',
                    )}
                    className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                  />
                  <input
                    type="text"
                    value={filDeptAr}
                    onChange={(e) => setFilDeptAr(e.target.value)}
                    placeholder={tr(
                      lang,
                      'Département AR (optionnel)',
                      'Department AR (optional)',
                      'الشعبة بالعربية',
                    )}
                    className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                  />
                </div>

                <button
                  type="submit"
                  className="min-h-[40px] px-5 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center gap-1.5"
                >
                  <CheckCircle2 className="w-4 h-4" />
                  <span>{tr(lang, 'Enregistrer la filière', 'Save program', 'حفظ المسلك')}</span>
                </button>
              </motion.form>
            )}

            <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
              {filieres.map((f) => {
                const count = serverSessions.filter((s) => s.filiere === f.code).length;
                return (
                  <div
                    key={f.code}
                    className="px-4 py-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
                  >
                    <div className="min-w-0">
                      <div className="flex items-center gap-2 text-sm">
                        <span className="font-display font-bold text-[#1A73E8] dark:text-[#60A5FA] shrink-0">
                          {f.code}
                        </span>
                        <span className="text-[#94A3B8]" aria-hidden="true">
                          ·
                        </span>
                        <span className="font-display font-semibold truncate text-[#0F172A] dark:text-white">
                          {getFiliereLabel(f, lang)}
                        </span>
                      </div>
                      <div className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5 truncate">
                        {getFiliereDeptLabel(f, lang)} ·{' '}
                        <span className="font-mono tabular-nums">
                          {count} {tr(lang, 'séances', 'sessions', 'حصة')}
                        </span>
                      </div>
                    </div>

                    <div className="flex items-center gap-2 shrink-0">
                      <button
                        type="button"
                        onClick={() => openFiliereEdit(f)}
                        className="min-h-[36px] px-3 rounded-[10px] bg-[#EEF2F7] dark:bg-white/[0.08] text-[#0F172A] dark:text-white text-xs font-semibold"
                      >
                        {tr(lang, 'Modifier', 'Edit', 'تعديل')}
                      </button>
                      <button
                        type="button"
                        onClick={() => handleRequestDeleteStructure('filiere', f.code)}
                        aria-label={tr(lang, 'Supprimer', 'Delete', 'حذف')}
                        className="min-h-[36px] min-w-[36px] rounded-[10px] border border-black/[0.08] dark:border-white/[0.08] text-[#64748B] hover:text-[#DC2626] flex items-center justify-center"
                      >
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </div>
                  </div>
                );
              })}
            </div>
          </div>

          {/* Section 2: Semestres & Groupes side-by-side */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            {/* Semestres */}
            <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-5 space-y-4">
              <div className="flex items-center justify-between">
                <h3 className="font-display font-semibold text-sm text-[#0F172A] dark:text-white">
                  {tr(lang, 'Semestres', 'Semesters', 'الفصول الدراسية')}
                </h3>
                <span className="font-mono text-xs tabular-nums text-[#64748B]">
                  {semestres.length}
                </span>
              </div>

              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  const res = adminAddSemestre(newSemInput);
                  if (res.ok) setNewSemInput('');
                }}
                className="flex items-center gap-2"
              >
                <input
                  type="text"
                  value={newSemInput}
                  onChange={(e) => setNewSemInput(e.target.value.toUpperCase())}
                  placeholder={tr(lang, 'Ex. S7, M1…', 'e.g. S7, M1…', 'مثال S7 أو M1')}
                  className="flex-1 min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                />
                <button
                  type="submit"
                  className="min-h-[40px] px-4 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center gap-1 whitespace-nowrap shrink-0"
                >
                  <Plus className="w-3.5 h-3.5" />
                  <span>{tr(lang, 'Ajouter', 'Add', 'إضافة')}</span>
                </button>
              </form>

              <div className="divide-y divide-black/[0.05] dark:divide-white/[0.06]">
                {semestres.map((sem) => {
                  const count = serverSessions.filter((s) => s.semestre === sem).length;
                  return (
                    <div
                      key={sem}
                      className="py-2.5 flex items-center justify-between gap-2 text-xs"
                    >
                      <div className="flex items-center gap-2.5">
                        <span className="font-mono font-semibold text-sm text-[#0F172A] dark:text-white">
                          {sem}
                        </span>
                        <span className="text-[#94A3B8]" aria-hidden="true">
                          ·
                        </span>
                        <span className="font-mono tabular-nums text-[#64748B]">
                          {count} {tr(lang, 'séances', 'sessions', 'حصة')}
                        </span>
                      </div>
                      <button
                        type="button"
                        onClick={() => handleRequestDeleteStructure('semestre', sem)}
                        aria-label={`${tr(lang, 'Supprimer', 'Delete', 'حذف')} ${sem}`}
                        className="min-h-[34px] min-w-[34px] rounded-lg text-[#64748B] hover:text-[#DC2626] flex items-center justify-center"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                    </div>
                  );
                })}
              </div>
            </div>

            {/* Groupes */}
            <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-5 space-y-4">
              <div className="flex items-center justify-between">
                <h3 className="font-display font-semibold text-sm text-[#0F172A] dark:text-white">
                  {tr(lang, 'Groupes & sections', 'Groups & sections', 'الأفواج والمجموعات')}
                </h3>
                <span className="font-mono text-xs tabular-nums text-[#64748B]">
                  {groupes.length}
                </span>
              </div>

              <form
                onSubmit={(e) => {
                  e.preventDefault();
                  const res = adminAddGroupe(newGrpInput);
                  if (res.ok) setNewGrpInput('');
                }}
                className="flex items-center gap-2"
              >
                <input
                  type="text"
                  value={newGrpInput}
                  onChange={(e) => setNewGrpInput(e.target.value.toUpperCase())}
                  placeholder={tr(lang, 'Ex. G4, G5, SEC-A…', 'e.g. G4, G5, SEC-A…', 'مثال G4 أو SEC-A')}
                  className="flex-1 min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                />
                <button
                  type="submit"
                  className="min-h-[40px] px-4 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center gap-1 whitespace-nowrap shrink-0"
                >
                  <Plus className="w-3.5 h-3.5" />
                  <span>{tr(lang, 'Ajouter', 'Add', 'إضافة')}</span>
                </button>
              </form>

              <div className="divide-y divide-black/[0.05] dark:divide-white/[0.06]">
                {groupes.map((grp) => {
                  const count = serverSessions.filter((s) => s.groupe === grp).length;
                  return (
                    <div
                      key={grp}
                      className="py-2.5 flex items-center justify-between gap-2 text-xs"
                    >
                      <div className="flex items-center gap-2.5">
                        <span className="font-mono font-semibold text-sm text-[#0F172A] dark:text-white">
                          {grp}
                        </span>
                        <span className="text-[#94A3B8]" aria-hidden="true">
                          ·
                        </span>
                        <span className="font-mono tabular-nums text-[#64748B]">
                          {count} {tr(lang, 'séances', 'sessions', 'حصة')}
                        </span>
                      </div>
                      <button
                        type="button"
                        onClick={() => handleRequestDeleteStructure('groupe', grp)}
                        aria-label={`${tr(lang, 'Supprimer', 'Delete', 'حذف')} ${grp}`}
                        className="min-h-[34px] min-w-[34px] rounded-lg text-[#64748B] hover:text-[#DC2626] flex items-center justify-center"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                    </div>
                  );
                })}
              </div>
            </div>
          </div>

          {/* Section 3: Timetable Cloner Tool */}
          <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-5 space-y-4">
            <div>
              <h3 className="font-display font-semibold text-sm text-[#0F172A] dark:text-white">
                {tr(
                  lang,
                  'Dupliquer un emploi du temps vers un nouveau groupe ou filière',
                  'Clone a timetable to a new group or program',
                  'نسخ جدول حصص إلى فوج أو مسلك جديد',
                )}
              </h3>
              <p className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5">
                {tr(
                  lang,
                  'Copiez instantanément toutes les séances d’un parcours existant vers un nouveau groupe.',
                  'Copy all sessions from an existing track to populate a newly added group in one click.',
                  'انسخ جميع الحصص من مسار موجود لتجهيز فوج جديد بنقرة واحدة.',
                )}
              </p>
            </div>

            <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
              <div className="space-y-2">
                <div className="text-[11px] font-medium text-[#64748B]">
                  {tr(lang, 'Parcours source', 'Source track', 'المسار المصدر')}
                </div>
                <div className="grid grid-cols-3 gap-2">
                  <select
                    value={cloneFromFil}
                    onChange={(e) => setCloneFromFil(e.target.value)}
                    className="min-h-[38px] px-2.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-medium"
                  >
                    {filieres.map((f) => (
                      <option key={f.code} value={f.code}>
                        {f.code}
                      </option>
                    ))}
                  </select>
                  <select
                    value={cloneFromSem}
                    onChange={(e) => setCloneFromSem(e.target.value)}
                    className="min-h-[38px] px-2.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                  >
                    {semestres.map((s) => (
                      <option key={s} value={s}>
                        {s}
                      </option>
                    ))}
                  </select>
                  <select
                    value={cloneFromGrp}
                    onChange={(e) => setCloneFromGrp(e.target.value)}
                    className="min-h-[38px] px-2.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                  >
                    {groupes.map((g) => (
                      <option key={g} value={g}>
                        {g}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              <div className="space-y-2">
                <div className="text-[11px] font-medium text-[#64748B]">
                  {tr(lang, 'Destination', 'Target track', 'المسار الوجهة')}
                </div>
                <div className="grid grid-cols-3 gap-2">
                  <select
                    value={cloneToFil}
                    onChange={(e) => setCloneToFil(e.target.value)}
                    className="min-h-[38px] px-2.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-medium"
                  >
                    {filieres.map((f) => (
                      <option key={f.code} value={f.code}>
                        {f.code}
                      </option>
                    ))}
                  </select>
                  <select
                    value={cloneToSem}
                    onChange={(e) => setCloneToSem(e.target.value)}
                    className="min-h-[38px] px-2.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                  >
                    {semestres.map((s) => (
                      <option key={s} value={s}>
                        {s}
                      </option>
                    ))}
                  </select>
                  <select
                    value={cloneToGrp}
                    onChange={(e) => setCloneToGrp(e.target.value)}
                    className="min-h-[38px] px-2.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                  >
                    {groupes.map((g) => (
                      <option key={g} value={g}>
                        {g}
                      </option>
                    ))}
                  </select>
                </div>
              </div>
            </div>

            <button
              type="button"
              onClick={() =>
                adminDuplicateScopeSessions(
                  { filiere: cloneFromFil, semestre: cloneFromSem, groupe: cloneFromGrp },
                  { filiere: cloneToFil, semestre: cloneToSem, groupe: cloneToGrp },
                )
              }
              className="min-h-[40px] px-4 rounded-xl bg-[#0F172A] dark:bg-white text-white dark:text-[#0F172A] text-xs font-semibold inline-flex items-center gap-1.5 whitespace-nowrap"
            >
              <Copy className="w-3.5 h-3.5" />
              <span>
                {tr(
                  lang,
                  `Dupliquer ${cloneFromFil} ${cloneFromSem} ${cloneFromGrp} → ${cloneToFil} ${cloneToSem} ${cloneToGrp}`,
                  `Clone ${cloneFromFil} ${cloneFromSem} ${cloneFromGrp} → ${cloneToFil} ${cloneToSem} ${cloneToGrp}`,
                  `نسخ ${cloneFromFil} ${cloneFromSem} ${cloneFromGrp} ← ${cloneToFil} ${cloneToSem} ${cloneToGrp}`,
                )}
              </span>
            </button>
          </div>
        </div>
      )}

      {/* TAB 3: SESSIONS FULL CRUD */}
      {adminTab === 'sessions' && (
        <div className="space-y-4">
          <div className="space-y-2.5">
            <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2.5">
              <div className="relative flex-1">
                <Search className="w-4 h-4 text-[#64748B] absolute top-1/2 -translate-y-1/2 start-3.5" />
                <input
                  type="search"
                  value={sessionQuery}
                  onChange={(e) => setSessionQuery(e.target.value)}
                  placeholder={t.searchPlaceholder}
                  className="w-full min-h-[40px] ps-10 pe-4 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
              </div>

              <div className="flex items-center gap-2 shrink-0">
                {exactScopeSelected && filteredSessions.length > 0 && (
                  confirmClearScope ? (
                    <div className="flex items-center gap-1.5">
                      <button
                        type="button"
                        onClick={() => {
                          adminClearScopeSessions({
                            filiere: adminFiliere,
                            semestre: adminSemestre,
                            groupe: adminGroupe,
                          });
                          setConfirmClearScope(false);
                        }}
                        className="min-h-[40px] px-3 rounded-xl bg-[#DC2626] text-white text-xs font-semibold whitespace-nowrap"
                      >
                        {tr(lang, 'Confirmer', 'Confirm', 'تأكيد')}
                      </button>
                      <button
                        type="button"
                        onClick={() => setConfirmClearScope(false)}
                        className="min-h-[40px] px-2.5 rounded-xl bg-white dark:bg-[#11151D] border border-black/10 text-xs"
                      >
                        {tr(lang, 'Annuler', 'Cancel', 'إلغاء')}
                      </button>
                    </div>
                  ) : (
                    <button
                      type="button"
                      onClick={() => setConfirmClearScope(true)}
                      className="min-h-[40px] px-3 rounded-xl bg-white dark:bg-[#11151D] border border-[#FECACA] dark:border-[#991B1B] text-[#DC2626] dark:text-[#FCA5A5] text-xs font-medium whitespace-nowrap"
                    >
                      {tr(lang, 'Vider ce groupe', 'Clear group', 'تفريغ الفوج')}
                    </button>
                  )
                )}

                <button
                  type="button"
                  onClick={() => {
                    setConflictMsg(null);
                    setEditingSession(null);
                    setNewFiliere(adminFiliere === 'ALL' ? filieres[0]?.code ?? prefs.filiere : adminFiliere);
                    setNewSemestre(adminSemestre === 'ALL' ? semestres[0] ?? prefs.semestre : adminSemestre);
                    setNewGroupe(adminGroupe === 'ALL' ? groupes[0] ?? prefs.groupe : adminGroupe);
                    setAddingOpen((v) => !v);
                  }}
                  className="min-h-[40px] px-4 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center justify-center gap-1.5 whitespace-nowrap"
                >
                  <Plus className="w-4 h-4" />
                  <span>{tr(lang, 'Nouvelle séance', 'New session', 'إضافة حصة')}</span>
                </button>
              </div>
            </div>

            <div className="grid grid-cols-3 gap-2">
              <select
                value={adminFiliere}
                onChange={(e) => {
                  setEditingSession(null);
                  setConfirmClearScope(false);
                  setAdminFiliere(e.target.value);
                }}
                className="min-h-[38px] px-3 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-medium"
              >
                <option value="ALL">{tr(lang, 'Toutes filières', 'All programs', 'كل المسالك')}</option>
                {filieres.map((f) => (
                  <option key={f.code} value={f.code}>
                    {f.code}
                  </option>
                ))}
              </select>

              <select
                value={adminSemestre}
                onChange={(e) => {
                  setEditingSession(null);
                  setConfirmClearScope(false);
                  setAdminSemestre(e.target.value);
                }}
                className="min-h-[38px] px-3 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono font-semibold"
              >
                <option value="ALL">
                  {tr(lang, 'Tous les semestres', 'All semesters', 'كل الفصول')}
                </option>
                {semestres.map((s) => (
                  <option key={s} value={s}>
                    {s}
                  </option>
                ))}
              </select>

              <select
                value={adminGroupe}
                onChange={(e) => {
                  setEditingSession(null);
                  setConfirmClearScope(false);
                  setAdminGroupe(e.target.value);
                }}
                className="min-h-[38px] px-3 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono font-semibold"
              >
                <option value="ALL">{tr(lang, 'Tous les groupes', 'All groups', 'كل الأفواج')}</option>
                {groupes.map((g) => (
                  <option key={g} value={g}>
                    {g}
                  </option>
                ))}
              </select>
            </div>
          </div>

          {addingOpen && (
            <motion.form
              initial={{ opacity: 0, y: -6 }}
              animate={{ opacity: 1, y: 0 }}
              onSubmit={handleAddSession}
              className="bg-white dark:bg-[#11151D] border border-[#1A73E8] rounded-2xl p-5 space-y-3"
            >
              <div className="flex items-center justify-between">
                <h2 className="font-display font-semibold text-base">
                  {tr(lang, 'Créer une séance', 'Create a session', 'إضافة حصة جديدة')}
                </h2>
                <button
                  type="button"
                  onClick={() => {
                    setAddingOpen(false);
                    setConflictMsg(null);
                  }}
                  className="text-xs text-[#64748B] underline"
                >
                  {tr(lang, 'Annuler', 'Cancel', 'إلغاء')}
                </button>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <select
                  value={newFiliere}
                  onChange={(e) => setNewFiliere(e.target.value)}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                >
                  {filieres.map((f) => (
                    <option key={f.code} value={f.code}>
                      {f.code} · {getFiliereLabel(f, lang)}
                    </option>
                  ))}
                </select>
                <select
                  value={newSemestre}
                  onChange={(e) => setNewSemestre(e.target.value)}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                >
                  {semestres.map((s) => (
                    <option key={s} value={s}>
                      {s}
                    </option>
                  ))}
                </select>
                <select
                  value={newGroupe}
                  onChange={(e) => setNewGroupe(e.target.value)}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                >
                  {groupes.map((g) => (
                    <option key={g} value={g}>
                      {g}
                    </option>
                  ))}
                </select>

                <input
                  type="text"
                  value={newCode}
                  onChange={(e) => setNewCode(e.target.value)}
                  placeholder={tr(
                    lang,
                    'Code (ex. SMI-M35)',
                    'Code (e.g. SMI-M35)',
                    'رمز الوحدة (مثال SMI-M35)',
                  )}
                  className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                />
                <input
                  type="text"
                  required
                  value={newModuleFr}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setNewModuleFr(e.target.value);
                  }}
                  placeholder={tr(lang, 'Intitulé du module', 'Module title', 'اسم الوحدة')}
                  className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
                <input
                  type="text"
                  value={newModuleAr}
                  onChange={(e) => setNewModuleAr(e.target.value)}
                  placeholder={tr(
                    lang,
                    'Intitulé en arabe (optionnel)',
                    'Arabic title (optional)',
                    'اسم الوحدة بالعربية',
                  )}
                  className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />

                <input
                  type="text"
                  required
                  value={newTeacher}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setNewTeacher(e.target.value);
                  }}
                  placeholder={tr(
                    lang,
                    'Enseignant (ex. Pr. Benali)',
                    'Instructor (e.g. Pr. Benali)',
                    'الأستاذ (مثال: د. بنعلي)',
                  )}
                  className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
                <select
                  value={newType}
                  onChange={(e) => setNewType(e.target.value as FsoSessionType)}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                >
                  <option value="Cours">{t.typeCours}</option>
                  <option value="TD">{t.typeTD}</option>
                  <option value="TP">{t.typeTP}</option>
                </select>
                <select
                  value={newRoomId}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setNewRoomId(e.target.value);
                  }}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                >
                  {rooms.map((r) => {
                    const isFree = freeRoomsAdd.some((fr) => fr.id === r.id);
                    return (
                      <option key={r.id} value={r.id}>
                        {getRoomLabel(r, lang)} ({r.capacity}){' '}
                        {isFree
                          ? ''
                          : `· ${tr(lang, 'Occupée', 'Booked', 'محجوزة')}`}
                      </option>
                    );
                  })}
                </select>

                <select
                  value={newDayIndex}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setNewDayIndex(Number(e.target.value));
                  }}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                >
                  {dayNames.map((d, i) => (
                    <option key={d} value={i}>
                      {d}
                    </option>
                  ))}
                </select>
                <select
                  value={newStartHour}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setNewStartHour(Number(e.target.value));
                  }}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono sm:col-span-2"
                >
                  {OFFICIAL_FSO_SLOTS.map((h) => (
                    <option key={h} value={h}>
                      {formatFsoHour(h)} – {formatFsoHour(h + 2)}
                    </option>
                  ))}
                </select>
              </div>

              <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] tabular-nums">
                {tr(
                  lang,
                  `Salles libres sur ce créneau (${freeRoomsAdd.length}/${rooms.length}) :`,
                  `Free rooms at this slot (${freeRoomsAdd.length}/${rooms.length}):`,
                  `القاعات المتاحة في هذا التوقيت (${freeRoomsAdd.length}/${rooms.length}):`,
                )}{' '}
                <span className="font-medium text-[#0F766E] dark:text-[#5EEAD4]">
                  {freeRoomsAdd.map((r) => getRoomLabel(r, lang)).join(' · ') ||
                    tr(lang, 'Aucune', 'None', 'لا يوجد')}
                </span>
              </div>

              {conflictMsg && (
                <div className="p-3 rounded-xl bg-[#FEF2F2] border border-[#FECACA] text-xs text-[#991B1B] font-semibold flex items-center gap-2">
                  <AlertTriangle className="w-4 h-4 shrink-0" />
                  <span>{conflictMsg}</span>
                </div>
              )}

              <button
                type="submit"
                className="min-h-[42px] px-5 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center gap-1.5"
              >
                <CheckCircle2 className="w-4 h-4" />
                <span>{tr(lang, 'Enregistrer la séance', 'Save session', 'إضافة الحصة')}</span>
              </button>
            </motion.form>
          )}

          {editingSession && (
            <motion.form
              initial={{ opacity: 0, y: -6 }}
              animate={{ opacity: 1, y: 0 }}
              onSubmit={handleSaveEdit}
              className="bg-white dark:bg-[#11151D] border border-[#1A73E8] rounded-2xl p-5 space-y-3"
            >
              <div className="flex items-center justify-between">
                <h2 className="font-display font-semibold text-base tracking-tight">
                  {tr(lang, 'Modifier', 'Edit', 'تعديل')} · {editingSession.moduleCode}
                </h2>
                <button
                  type="button"
                  onClick={() => {
                    setEditingSession(null);
                    setConflictMsg(null);
                  }}
                  className="text-xs text-[#64748B] underline"
                >
                  {tr(lang, 'Annuler', 'Cancel', 'إلغاء')}
                </button>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-3">
                <select
                  value={editingSession.filiere}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setEditingSession({ ...editingSession, filiere: e.target.value });
                  }}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                >
                  {filieres.map((f) => (
                    <option key={f.code} value={f.code}>
                      {f.code}
                    </option>
                  ))}
                </select>
                <select
                  value={editingSession.semestre}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setEditingSession({ ...editingSession, semestre: e.target.value });
                  }}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                >
                  {semestres.map((s) => (
                    <option key={s} value={s}>
                      {s}
                    </option>
                  ))}
                </select>
                <select
                  value={editingSession.groupe}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setEditingSession({ ...editingSession, groupe: e.target.value });
                  }}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                >
                  {groupes.map((g) => (
                    <option key={g} value={g}>
                      {g}
                    </option>
                  ))}
                </select>

                <input
                  type="text"
                  value={editingSession.moduleFr}
                  onChange={(e) =>
                    setEditingSession({
                      ...editingSession,
                      moduleFr: e.target.value,
                      moduleEn: e.target.value,
                    })
                  }
                  placeholder={tr(lang, 'Intitulé du module', 'Module title', 'اسم الوحدة')}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
                <input
                  type="text"
                  value={editingSession.teacher}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setEditingSession({ ...editingSession, teacher: e.target.value });
                  }}
                  placeholder={tr(lang, 'Enseignant', 'Instructor', 'الأستاذ')}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
                <select
                  value={editingSession.type}
                  onChange={(e) =>
                    setEditingSession({
                      ...editingSession,
                      type: e.target.value as FsoSessionType,
                    })
                  }
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                >
                  <option value="Cours">{t.typeCours}</option>
                  <option value="TD">{t.typeTD}</option>
                  <option value="TP">{t.typeTP}</option>
                </select>
                <select
                  value={editingSession.roomId}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setEditingSession({ ...editingSession, roomId: e.target.value });
                  }}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                >
                  {rooms.map((r) => {
                    const isFree = freeRoomsEdit.some((fr) => fr.id === r.id);
                    return (
                      <option key={r.id} value={r.id}>
                        {getRoomLabel(r, lang)} ({r.capacity}){' '}
                        {isFree ? '' : `· ${tr(lang, 'Occupée', 'Booked', 'محجوزة')}`}
                      </option>
                    );
                  })}
                </select>
                <select
                  value={editingSession.dayIndex}
                  onChange={(e) => {
                    setConflictMsg(null);
                    setEditingSession({ ...editingSession, dayIndex: Number(e.target.value) });
                  }}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                >
                  {dayNames.map((d, i) => (
                    <option key={d} value={i}>
                      {d}
                    </option>
                  ))}
                </select>
                <select
                  value={editingSession.startHour}
                  onChange={(e) => {
                    const st = Number(e.target.value);
                    setConflictMsg(null);
                    setEditingSession({ ...editingSession, startHour: st, endHour: st + 2 });
                  }}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                >
                  {Array.from(new Set([...OFFICIAL_FSO_SLOTS, editingSession.startHour]))
                    .sort((a, b) => a - b)
                    .map((h) => (
                      <option key={h} value={h}>
                        {formatFsoHour(h)} – {formatFsoHour(h + 2)}
                      </option>
                    ))}
                </select>
              </div>

              {conflictMsg && (
                <div className="p-3 rounded-xl bg-[#FEF2F2] border border-[#FECACA] text-xs text-[#991B1B] font-semibold flex items-center gap-2">
                  <AlertTriangle className="w-4 h-4 shrink-0" />
                  <span>{conflictMsg}</span>
                </div>
              )}

              <button
                type="submit"
                className="min-h-[42px] px-5 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center gap-1.5"
              >
                <CheckCircle2 className="w-4 h-4" />
                <span>{tr(lang, 'Enregistrer', 'Save changes', 'حفظ التعديلات')}</span>
              </button>
            </motion.form>
          )}

          <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
            {filteredSessions.length === 0 ? (
              <div className="p-8 text-center space-y-2">
                <div className="text-xs text-[#64748B]">{t.noSessionsDay}</div>
                <button
                  type="button"
                  onClick={() => {
                    setConflictMsg(null);
                    setEditingSession(null);
                    setNewFiliere(adminFiliere === 'ALL' ? filieres[0]?.code ?? prefs.filiere : adminFiliere);
                    setNewSemestre(adminSemestre === 'ALL' ? semestres[0] ?? prefs.semestre : adminSemestre);
                    setNewGroupe(adminGroupe === 'ALL' ? groupes[0] ?? prefs.groupe : adminGroupe);
                    setAddingOpen(true);
                  }}
                  className="text-xs font-semibold text-[#1A73E8] hover:underline"
                >
                  {tr(lang, 'Ajouter la première séance', 'Add first session', 'إضافة أول حصة')}
                </button>
              </div>
            ) : (
              filteredSessions.map((sess) => {
                const room = rooms.find((r) => r.id === sess.roomId);
                const cancelled = sess.status === 'cancelled';
                return (
                  <div
                    key={sess.id}
                    className="px-4 py-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
                  >
                    <div className="min-w-0">
                      <div className="text-xs font-mono tabular-nums text-[#64748B] dark:text-[#94A3B8]">
                        {sess.filiere} {sess.semestre} {sess.groupe} · {dayNames[sess.dayIndex]} ·{' '}
                        {formatFsoHour(sess.startHour)}–{formatFsoHour(sess.endHour)} ·{' '}
                        {getSessionTypeLabel(sess.type, t)}
                        {cancelled ? ` · ${t.cancelledTag}` : ''}
                      </div>
                      <div
                        className={`font-display font-semibold text-sm mt-0.5 ${
                          cancelled ? 'line-through text-[#DC2626]' : ''
                        }`}
                      >
                        {getModuleLabel(sess, lang)}
                      </div>
                      <div className="text-xs text-[#475569] dark:text-[#CBD5E1] mt-0.5">
                        {getRoomLabel(room, lang)} · {sess.teacher}
                      </div>
                    </div>

                    <div className="flex items-center gap-2 shrink-0">
                      <button
                        type="button"
                        onClick={() => {
                          setConflictMsg(null);
                          setAddingOpen(false);
                          setEditingSession(sess);
                        }}
                        className="min-h-[36px] px-3 rounded-[10px] bg-[#EEF2F7] dark:bg-white/[0.08] text-[#0F172A] dark:text-white text-xs font-semibold whitespace-nowrap"
                      >
                        {tr(lang, 'Modifier', 'Edit', 'تعديل')}
                      </button>
                      <button
                        type="button"
                        onClick={() => adminToggleCancelSession(sess.id)}
                        className={`min-h-[36px] px-3 rounded-[10px] border text-xs font-semibold inline-flex items-center gap-1 whitespace-nowrap ${
                          cancelled
                            ? 'border-[#BBF7D0] bg-[#F0FDF4] text-[#166534]'
                            : 'border-[#FECACA] bg-[#FEF2F2] text-[#991B1B]'
                        }`}
                      >
                        <Ban className="w-3.5 h-3.5" />
                        <span>
                          {cancelled
                            ? tr(lang, 'Rétablir', 'Restore', 'استئناف')
                            : tr(lang, 'Annuler', 'Cancel', 'إلغاء')}
                        </span>
                      </button>
                      <button
                        type="button"
                        onClick={() => {
                          if (editingSession?.id === sess.id) setEditingSession(null);
                          adminDeleteSession(sess.id);
                        }}
                        aria-label={tr(lang, 'Supprimer', 'Delete', 'حذف')}
                        className="min-h-[36px] min-w-[36px] rounded-[10px] border border-black/[0.08] dark:border-white/[0.08] text-[#64748B] hover:text-[#DC2626] flex items-center justify-center"
                      >
                        <Trash2 className="w-4 h-4" />
                      </button>
                    </div>
                  </div>
                );
              })
            )}
          </div>
        </div>
      )}

      {/* TAB 4: ROOMS / LOCAUX CRUD */}
      {adminTab === 'rooms' && (
        <div className="space-y-4">
          <div className="flex items-center justify-between gap-3">
            <div className="text-sm font-display font-semibold tabular-nums">
              {rooms.length} {tr(lang, 'locaux configurés', 'configured rooms', 'قاعات ومدرجات')}
            </div>
            <button
              type="button"
              onClick={openRoomCreate}
              className="min-h-[38px] px-4 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center gap-1.5 whitespace-nowrap"
            >
              <Plus className="w-4 h-4" />
              <span>{tr(lang, 'Nouveau local', 'New room', 'إضافة قاعة')}</span>
            </button>
          </div>

          {roomFormOpen && (
            <form
              onSubmit={handleSaveRoom}
              className="bg-white dark:bg-[#11151D] border border-[#1A73E8] rounded-2xl p-5 space-y-3"
            >
              <div className="flex items-center justify-between">
                <h2 className="font-display font-semibold text-base">
                  {editingRoom
                    ? tr(lang, 'Modifier le local', 'Edit room', 'تعديل القاعة')
                    : tr(lang, 'Ajouter un local', 'Add room', 'إضافة قاعة جديدة')}
                </h2>
                <button
                  type="button"
                  onClick={() => setRoomFormOpen(false)}
                  className="text-xs text-[#64748B] underline"
                >
                  {tr(lang, 'Annuler', 'Cancel', 'إلغاء')}
                </button>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <input
                  type="text"
                  required
                  value={roomNameFr}
                  onChange={(e) => setRoomNameFr(e.target.value)}
                  placeholder={tr(
                    lang,
                    'Nom de la salle (ex. Amphi C)',
                    'Room name (e.g. Hall C)',
                    'اسم القاعة (مثال: المدرج C)',
                  )}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
                <input
                  type="text"
                  value={roomNameEn}
                  onChange={(e) => setRoomNameEn(e.target.value)}
                  placeholder={tr(lang, 'Nom EN (optionnel)', 'English name', 'الاسم بالإنجليزية')}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
                <input
                  type="text"
                  value={roomNameAr}
                  onChange={(e) => setRoomNameAr(e.target.value)}
                  placeholder={tr(
                    lang,
                    'Nom AR (optionnel)',
                    'Arabic name (optional)',
                    'الاسم بالعربية',
                  )}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
                <input
                  type="text"
                  value={roomBuildingFr}
                  onChange={(e) => setRoomBuildingFr(e.target.value)}
                  placeholder={tr(
                    lang,
                    'Bâtiment et étage',
                    'Building & floor',
                    'الجناح والطابق',
                  )}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
                <input
                  type="text"
                  value={roomBuildingAr}
                  onChange={(e) => setRoomBuildingAr(e.target.value)}
                  placeholder={tr(
                    lang,
                    'Bâtiment AR (optionnel)',
                    'Building in Arabic (optional)',
                    'الجناح بالعربية',
                  )}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                />
                <select
                  value={roomCategory}
                  onChange={(e) => setRoomCategory(e.target.value as 'amphi' | 'td' | 'labo')}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
                >
                  <option value="amphi">
                    {tr(lang, 'Amphithéâtre', 'Lecture Hall', 'مدرج')}
                  </option>
                  <option value="td">{tr(lang, 'Salle TD', 'TD Room', 'قاعة الأشغال الموجهة')}</option>
                  <option value="labo">{tr(lang, 'Laboratoire', 'Laboratory', 'مختبر')}</option>
                </select>
                <input
                  type="number"
                  min={10}
                  max={500}
                  value={roomCapacity}
                  onChange={(e) => setRoomCapacity(Number(e.target.value))}
                  placeholder={tr(lang, 'Capacité', 'Capacity', 'السعة')}
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                />
                <input
                  type="number"
                  min={8}
                  max={92}
                  value={roomMapX}
                  onChange={(e) => setRoomMapX(Number(e.target.value))}
                  placeholder="Plan X %"
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                />
                <input
                  type="number"
                  min={10}
                  max={90}
                  value={roomMapY}
                  onChange={(e) => setRoomMapY(Number(e.target.value))}
                  placeholder="Plan Y %"
                  className="min-h-[40px] px-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                />
              </div>

              <button
                type="submit"
                className="min-h-[40px] px-5 rounded-xl bg-[#1A73E8] text-white text-xs font-semibold"
              >
                {tr(lang, 'Enregistrer', 'Save room', 'حفظ')}
              </button>
            </form>
          )}

          <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl divide-y divide-black/[0.05] dark:divide-white/[0.06] overflow-hidden">
            {rooms.map((room) => (
              <div
                key={room.id}
                className="px-4 py-3.5 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
              >
                <div className="min-w-0">
                  <div className="font-display font-semibold text-sm">{getRoomLabel(room, lang)}</div>
                  <div className="text-xs text-[#64748B] dark:text-[#94A3B8] mt-0.5 tabular-nums">
                    {getRoomBuildingLabel(room, lang)} · {room.capacity} {t.placesLabel}
                  </div>
                </div>
                <div className="flex items-center gap-2 shrink-0">
                  <button
                    type="button"
                    onClick={() => openRoomEdit(room)}
                    className="min-h-[36px] px-3 rounded-[10px] bg-[#EEF2F7] dark:bg-white/[0.08] text-[#0F172A] dark:text-white text-xs font-semibold"
                  >
                    {tr(lang, 'Modifier', 'Edit', 'تعديل')}
                  </button>
                  <button
                    type="button"
                    onClick={() => adminDeleteRoom(room.id)}
                    aria-label={tr(lang, 'Supprimer', 'Delete', 'حذف')}
                    className="min-h-[36px] min-w-[36px] rounded-[10px] border border-black/[0.08] dark:border-white/[0.08] text-[#64748B] hover:text-[#DC2626] flex items-center justify-center"
                  >
                    <Trash2 className="w-4 h-4" />
                  </button>
                </div>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* TAB 5: ANNOUNCEMENTS, SECURITY & BACKUP SYSTEM */}
      {adminTab === 'alerts' && (
        <div className="space-y-5">
          <form
            onSubmit={handlePublishAnnouncement}
            className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-5 space-y-3.5"
          >
            <h2 className="font-display font-semibold text-base">
              {tr(
                lang,
                'Diffuser une annonce officielle',
                'Broadcast an official notice',
                'نشر إعلان رسمي للطلبة',
              )}
            </h2>
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
              <input
                type="text"
                required
                value={annTitleFr}
                onChange={(e) => setAnnTitleFr(e.target.value)}
                placeholder={tr(lang, 'Titre (FR)', 'Notice title (FR)', 'عنوان الإعلان (فرنسية)')}
                className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
              />
              <input
                type="text"
                value={annTitleEn}
                onChange={(e) => setAnnTitleEn(e.target.value)}
                placeholder={tr(lang, 'Titre EN (optionnel)', 'Title EN (optional)', 'العنوان بالإنجليزية')}
                className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
              />
              <input
                type="text"
                value={annTitleAr}
                onChange={(e) => setAnnTitleAr(e.target.value)}
                placeholder={tr(
                  lang,
                  'Titre AR (optionnel)',
                  'Arabic title (optional)',
                  'العنوان بالعربية',
                )}
                className="min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
              />
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
              <textarea
                rows={2}
                required
                value={annDetailFr}
                onChange={(e) => setAnnDetailFr(e.target.value)}
                placeholder={tr(
                  lang,
                  'Message destiné aux étudiants…',
                  'Message for students…',
                  'نص الإعلان للطلبة…',
                )}
                className="p-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
              />
              <textarea
                rows={2}
                value={annDetailAr}
                onChange={(e) => setAnnDetailAr(e.target.value)}
                placeholder={tr(
                  lang,
                  'Message en arabe (optionnel)…',
                  'Message in Arabic (optional)…',
                  'نص الإعلان بالعربية…',
                )}
                className="p-3 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs"
              />
            </div>

            <button
              type="submit"
              className="min-h-[40px] px-5 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white text-xs font-semibold inline-flex items-center gap-1.5"
            >
              <Send className="w-3.5 h-3.5" />
              <span>{tr(lang, 'Publier l’annonce', 'Publish notice', 'نشر الإعلان')}</span>
            </button>
          </form>

          {/* Active Notices List */}
          <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl overflow-hidden">
            <div className="px-4 py-3 border-b border-black/[0.05] dark:border-white/[0.06] flex items-center justify-between">
              <span className="font-display font-semibold text-sm">
                {tr(lang, 'Annonces actives', 'Active notices', 'الإعلانات الحالية')} ({alerts.length})
              </span>
              {alerts.length > 0 && (
                confirmClearAlerts ? (
                  <div className="flex items-center gap-2">
                    <button
                      type="button"
                      onClick={() => {
                        adminClearAllAlerts();
                        setConfirmClearAlerts(false);
                      }}
                      className="text-xs font-semibold text-[#DC2626] hover:underline"
                    >
                      {tr(lang, 'Confirmer', 'Confirm', 'تأكيد')}
                    </button>
                    <button
                      type="button"
                      onClick={() => setConfirmClearAlerts(false)}
                      className="text-xs text-[#64748B]"
                    >
                      {tr(lang, 'Annuler', 'Cancel', 'إلغاء')}
                    </button>
                  </div>
                ) : (
                  <button
                    type="button"
                    onClick={() => setConfirmClearAlerts(true)}
                    className="text-xs font-medium text-[#DC2626] hover:underline"
                  >
                    {tr(lang, 'Tout effacer', 'Clear all', 'مسح الكل')}
                  </button>
                )
              )}
            </div>
            <div className="divide-y divide-black/[0.05] dark:divide-white/[0.06]">
              {alerts.length === 0 ? (
                <div className="p-6 text-center text-xs text-[#64748B]">{t.noAlerts}</div>
              ) : (
                alerts.map((al) => (
                  <div key={al.id} className="px-4 py-3.5 flex items-center justify-between gap-3">
                    <div className="min-w-0">
                      <div className="font-display font-semibold text-sm truncate">
                        {getAlertTitle(al, lang)}
                      </div>
                      <div className="text-xs text-[#64748B] dark:text-[#94A3B8] truncate mt-0.5">
                        {getAlertDetail(al, lang)}
                      </div>
                    </div>
                    <button
                      type="button"
                      onClick={() => adminDeleteAlert(al.id)}
                      aria-label={tr(lang, 'Supprimer', 'Delete', 'حذف')}
                      className="min-h-[36px] min-w-[36px] rounded-[10px] border border-black/[0.08] dark:border-white/[0.08] text-[#64748B] hover:text-[#DC2626] flex items-center justify-center shrink-0"
                    >
                      <Trash2 className="w-4 h-4" />
                    </button>
                  </div>
                ))
              )}
            </div>
          </div>

          {/* Security & Data Governance */}
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            <form
              onSubmit={(e) => {
                e.preventDefault();
                const res = adminChangeAccessCode(newAdminCode);
                if (res.ok) setNewAdminCode('');
              }}
              className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-5 space-y-3"
            >
              <div className="flex items-center gap-2">
                <KeyRound className="w-4 h-4 text-[#1A73E8] dark:text-[#60A5FA]" />
                <h3 className="font-display font-semibold text-sm">
                  {tr(lang, 'Sécurité du portail', 'Portal security', 'أمان بوابة الإدارة')}
                </h3>
              </div>
              <p className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                {tr(
                  lang,
                  'Modifier le code d’accès requis pour ouvrir le mode Administration.',
                  'Update the access code required to unlock Administration mode.',
                  'تغيير رمز الولوج المطلوب لفتح بوابة الإدارة.',
                )}
              </p>
              <div className="flex items-center gap-2">
                <input
                  type="text"
                  minLength={4}
                  required
                  value={newAdminCode}
                  onChange={(e) => setNewAdminCode(e.target.value.toUpperCase())}
                  placeholder={tr(lang, 'Nouveau code (min. 4)', 'New code (min. 4)', 'الرمز الجديد')}
                  className="flex-1 min-h-[40px] px-3.5 rounded-xl bg-[#F8FAFC] dark:bg-[#090B0F] border border-black/[0.08] dark:border-white/[0.08] text-xs font-mono"
                />
                <button
                  type="submit"
                  className="min-h-[40px] px-4 rounded-xl bg-[#0F172A] dark:bg-white text-white dark:text-[#0F172A] text-xs font-semibold whitespace-nowrap shrink-0"
                >
                  {tr(lang, 'Mettre à jour', 'Update code', 'تحديث')}
                </button>
              </div>
            </form>

            <div className="bg-white dark:bg-[#11151D] border border-black/[0.06] dark:border-white/[0.07] rounded-2xl p-5 space-y-3">
              <h3 className="font-display font-semibold text-sm">
                {tr(lang, 'Sauvegarde & réinitialisation', 'Backup & reset', 'النسخ الاحتياطي وإعادة الضبط')}
              </h3>
              <p className="text-xs text-[#64748B] dark:text-[#94A3B8]">
                {tr(
                  lang,
                  'Exportez ou restaurez l’ensemble des filières, groupes, locaux et séances au format JSON.',
                  'Export or restore all programs, groups, rooms, and sessions as JSON.',
                  'تصدير أو استيراد جميع المسالك والأفواج والقاعات والحصص.',
                )}
              </p>
              <div className="flex flex-wrap items-center gap-2 pt-1">
                <button
                  type="button"
                  onClick={handleDownloadBackup}
                  className="min-h-[38px] px-3.5 rounded-xl bg-[#EEF2F7] dark:bg-white/[0.08] text-[#0F172A] dark:text-white text-xs font-semibold inline-flex items-center gap-1.5 whitespace-nowrap"
                >
                  <Download className="w-3.5 h-3.5" />
                  <span>{tr(lang, 'Exporter JSON', 'Export JSON', 'تصدير JSON')}</span>
                </button>

                <input
                  ref={fileInputRef}
                  type="file"
                  accept="application/json,.json"
                  onChange={handleImportFile}
                  className="hidden"
                />
                <button
                  type="button"
                  onClick={() => fileInputRef.current?.click()}
                  className="min-h-[38px] px-3.5 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-semibold inline-flex items-center gap-1.5 whitespace-nowrap"
                >
                  <Upload className="w-3.5 h-3.5" />
                  <span>{tr(lang, 'Importer JSON', 'Import JSON', 'استيراد JSON')}</span>
                </button>

                {confirmReset ? (
                  <div className="flex items-center gap-1.5">
                    <button
                      type="button"
                      onClick={() => {
                        resetAllData();
                        setConfirmReset(false);
                      }}
                      className="min-h-[38px] px-3.5 rounded-xl bg-[#DC2626] text-white text-xs font-semibold whitespace-nowrap"
                    >
                      {tr(lang, 'Confirmer reset', 'Confirm reset', 'تأكيد إعادة الضبط')}
                    </button>
                    <button
                      type="button"
                      onClick={() => setConfirmReset(false)}
                      className="min-h-[38px] px-3 rounded-xl border border-black/10 text-xs"
                    >
                      {tr(lang, 'Annuler', 'Cancel', 'إلغاء')}
                    </button>
                  </div>
                ) : (
                  <button
                    type="button"
                    onClick={() => setConfirmReset(true)}
                    className="min-h-[38px] px-3.5 rounded-xl border border-[#FECACA] dark:border-[#991B1B] text-[#DC2626] dark:text-[#FCA5A5] text-xs font-medium inline-flex items-center gap-1.5 whitespace-nowrap"
                  >
                    <RotateCcw className="w-3.5 h-3.5" />
                    <span>{tr(lang, 'Réinitialiser', 'Reset defaults', 'إعادة ضبط')}</span>
                  </button>
                )}
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
