export type FiliereCode = string;
export type SemestreCode = string;
export type GroupeCode = string;

export type FsoSessionType = 'Cours' | 'TD' | 'TP';
export type FsoSessionStatus = 'active' | 'room_changed' | 'cancelled';
export type ThemePreference = 'light' | 'dark' | 'auto';
export type AppLanguage = 'fr' | 'ar' | 'en';
export type ReminderMinutes = 5 | 15 | 30;
export type WeekViewMode = 'day' | 'grid' | 'month';

export interface FiliereInfo {
  code: FiliereCode;
  nameFr: string;
  nameEn: string;
  nameAr: string;
  departmentFr: string;
  departmentEn: string;
  departmentAr: string;
}

export interface FsoRoom {
  id: string;
  name: string;
  nameEn?: string;
  nameAr: string;
  building: string;
  buildingEn?: string;
  buildingAr: string;
  category: 'amphi' | 'td' | 'labo';
  capacity: number;
  imageUrl: string;
  mapX: number;
  mapY: number;
}

export interface FsoSession {
  id: string;
  filiere: FiliereCode;
  semestre: SemestreCode;
  groupe: GroupeCode;
  moduleCode: string;
  moduleFr: string;
  moduleEn?: string;
  moduleAr: string;
  type: FsoSessionType;
  teacher: string;
  roomId: string;
  dayIndex: number; // 0 = Lundi ... 5 = Samedi
  startHour: number; // 8.5 = 08:30
  endHour: number; // 10.5 = 10:30
  status: FsoSessionStatus;
  previousRoomId?: string;
  reminderEnabled: boolean;
  updatedAt: string;
}

export interface FsoAlert {
  id: string;
  kind: 'room_changed' | 'cancelled' | 'restored' | 'info';
  sessionId?: string;
  titleFr: string;
  titleEn?: string;
  titleAr: string;
  detailFr: string;
  detailEn?: string;
  detailAr: string;
  timestamp: string;
  read: boolean;
}

export interface AdminAuditEntry {
  id: string;
  actionFr: string;
  actionEn?: string;
  actionAr: string;
  target: string;
  timestamp: string;
}

export interface StudentPrefs {
  hasCompletedSetup: boolean;
  rememberProfile?: boolean;
  filiere: FiliereCode;
  semestre: SemestreCode;
  groupe: GroupeCode;
  reminderMinutes: ReminderMinutes;
  theme: ThemePreference;
  language: AppLanguage;
}
