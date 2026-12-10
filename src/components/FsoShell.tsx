import React, { useEffect, useRef, useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import {
  Bell,
  CalendarDays,
  ChevronLeft,
  Clock,
  RefreshCw,
  Settings,
  ShieldCheck,
  User,
  Wifi,
  WifiOff,
  X,
} from 'lucide-react';
import { useFso } from '../context/FsoContext';
import { tr } from '../data/i18n';
import { FsoCrestMark } from './FsoCrestMark';

export type FsoTab = 'today' | 'week' | 'alerts' | 'profile' | 'settings' | 'admin';

interface FsoShellProps {
  activeTab: FsoTab;
  onSelectTab: (tab: FsoTab) => void;
  onOpenAdmin: () => void;
  children: React.ReactNode;
}

const PULL_THRESHOLD = 54;
const MAX_PULL = 86;

export const FsoShell: React.FC<FsoShellProps> = ({
  activeTab,
  onSelectTab,
  onOpenAdmin,
  children,
}) => {
  const {
    prefs,
    t,
    offlineMode,
    lastSyncAt,
    alerts,
    isSyncing,
    syncNow,
    toast,
    dismissToast,
  } = useFso();

  const holdTimerRef = useRef<number | null>(null);
  const startYRef = useRef<number | null>(null);
  const pullingRef = useRef(false);
  const didPullDragRef = useRef(false);
  const [pullY, setPullY] = useState(0);

  const unreadAlerts = alerts.filter((a) => !a.read).length;
  const lang = prefs.language;

  // Discreet 700ms long-press on the desktop sidebar emblem opens Administration silently
  const startAdminHold = () => {
    if (holdTimerRef.current) window.clearTimeout(holdTimerRef.current);
    holdTimerRef.current = window.setTimeout(() => {
      onOpenAdmin();
    }, 700);
  };

  const cancelAdminHold = () => {
    if (holdTimerRef.current) {
      window.clearTimeout(holdTimerRef.current);
      holdTimerRef.current = null;
    }
  };

  // Hold indicator smoothly while syncing finishes
  useEffect(() => {
    if (!isSyncing && !pullingRef.current) {
      setPullY(0);
    }
  }, [isSyncing]);

  const isInteractiveTarget = (target: EventTarget | null) => {
    if (!(target instanceof HTMLElement)) return false;
    return Boolean(target.closest('input, textarea, select, option'));
  };

  const getPageScrollTop = () =>
    Math.max(
      window.scrollY || 0,
      document.documentElement?.scrollTop || 0,
      document.body?.scrollTop || 0,
    );

  const hasScrolledAncestor = (target: EventTarget | null) => {
    let el = target instanceof HTMLElement ? target : null;
    while (el && el !== document.body && el !== document.documentElement) {
      const style = window.getComputedStyle(el);
      if (
        (style.overflowY === 'auto' || style.overflowY === 'scroll') &&
        el.scrollTop > 2
      ) {
        return true;
      }
      el = el.parentElement;
    }
    return false;
  };

  const pullYRef = useRef(0);

  const beginPull = (clientY: number, target: EventTarget | null) => {
    if (
      isSyncing ||
      getPageScrollTop() > 2 ||
      hasScrolledAncestor(target) ||
      isInteractiveTarget(target)
    ) {
      startYRef.current = null;
      return;
    }
    startYRef.current = clientY;
    pullingRef.current = false;
    didPullDragRef.current = false;
    pullYRef.current = 0;
  };

  const movePull = (clientY: number) => {
    if (startYRef.current === null || isSyncing) return;
    if (getPageScrollTop() > 2) {
      startYRef.current = null;
      pullingRef.current = false;
      pullYRef.current = 0;
      setPullY(0);
      return;
    }
    const delta = clientY - startYRef.current;
    if (delta <= 12) {
      if (pullingRef.current) {
        pullingRef.current = false;
        pullYRef.current = 0;
        setPullY(0);
      }
      return;
    }
    pullingRef.current = true;
    didPullDragRef.current = true;
    const damped = Math.min(MAX_PULL, Math.pow(delta - 12, 0.78));
    pullYRef.current = damped;
    setPullY(damped);
  };

  const endPull = () => {
    if (startYRef.current === null) return;
    startYRef.current = null;
    const wasReady = pullYRef.current >= PULL_THRESHOLD;
    pullingRef.current = false;
    pullYRef.current = 0;
    if (wasReady && !isSyncing) {
      setPullY(44);
      syncNow();
    } else {
      setPullY(0);
    }
    if (didPullDragRef.current) {
      window.setTimeout(() => {
        didPullDragRef.current = false;
      }, 60);
    }
  };

  useEffect(() => {
    const onWinPointerMove = (e: PointerEvent) => {
      if (e.pointerType === 'mouse' && startYRef.current !== null) {
        movePull(e.clientY);
      }
    };
    const onWinPointerUp = (e: PointerEvent) => {
      if (e.pointerType === 'mouse' && startYRef.current !== null) {
        endPull();
      }
    };
    window.addEventListener('pointermove', onWinPointerMove);
    window.addEventListener('pointerup', onWinPointerUp);
    window.addEventListener('pointercancel', onWinPointerUp);
    return () => {
      window.removeEventListener('pointermove', onWinPointerMove);
      window.removeEventListener('pointerup', onWinPointerUp);
      window.removeEventListener('pointercancel', onWinPointerUp);
    };
  });

  const navItems: {
    id: FsoTab;
    label: string;
    icon: React.ComponentType<{ className?: string }>;
    badge?: number;
  }[] = [
    { id: 'today', label: t.navToday, icon: Clock },
    { id: 'week', label: t.navWeek, icon: CalendarDays },
    { id: 'alerts', label: t.navAlerts, icon: Bell, badge: unreadAlerts },
    { id: 'profile', label: t.navProfile, icon: User },
    { id: 'settings', label: t.navSettings, icon: Settings },
  ];

  const indicatorVisible = pullY > 6 || isSyncing;
  const pullProgress = Math.min(1, pullY / PULL_THRESHOLD);
  const pullReady = pullY >= PULL_THRESHOLD;

  return (
    <div
      className="min-h-screen bg-[#F5F6F8] dark:bg-[#090B0F] text-[#0F172A] dark:text-[#F1F5F9] flex flex-col lg:flex-row relative overscroll-y-contain"
      onClickCapture={(e) => {
        if (didPullDragRef.current) {
          e.preventDefault();
          e.stopPropagation();
        }
      }}
      onTouchStart={(e) => {
        if (e.touches.length === 1) beginPull(e.touches[0].clientY, e.target);
      }}
      onTouchMove={(e) => {
        if (e.touches.length === 1) movePull(e.touches[0].clientY);
      }}
      onTouchEnd={endPull}
      onTouchCancel={endPull}
      onPointerDown={(e) => {
        if (e.pointerType === 'mouse' && e.button === 0) beginPull(e.clientY, e.target);
      }}
    >
      {/* Desktop Sidebar */}
      <aside className="hidden lg:flex lg:flex-col lg:w-64 lg:shrink-0 bg-white dark:bg-[#0E1219] border-e border-black/[0.06] dark:border-white/[0.07] sticky top-0 h-screen no-print z-20">
        <div className="px-4 py-4 border-b border-black/[0.06] dark:border-white/[0.07]">
          <div className="flex items-center gap-3">
            <div
              onPointerDown={startAdminHold}
              onPointerUp={cancelAdminHold}
              onPointerLeave={cancelAdminHold}
              onPointerCancel={cancelAdminHold}
              className="cursor-default"
            >
              <FsoCrestMark size="md" />
            </div>
            <div className="min-w-0">
              <div className="font-display font-bold text-sm tracking-tight truncate">
                {t.appName}
              </div>
              <div className="text-[11px] font-mono tabular-nums text-[#64748B] dark:text-[#94A3B8] truncate mt-0.5">
                {prefs.filiere} · {prefs.semestre} · {prefs.groupe}
              </div>
            </div>
          </div>
        </div>

        <nav className="flex-1 px-2.5 py-3 space-y-0.5 overflow-y-auto" aria-label="Navigation FSO">
          {navItems.map((item) => {
            const Icon = item.icon;
            const active = activeTab === item.id;
            return (
              <button
                key={item.id}
                type="button"
                onClick={() => onSelectTab(item.id)}
                className={`relative w-full flex items-center justify-between px-3 py-2 rounded-xl text-[13px] transition-colors min-h-[40px] ${
                  active
                    ? 'text-[#0F172A] dark:text-white font-semibold'
                    : 'text-[#64748B] dark:text-[#94A3B8] hover:text-[#0F172A] dark:hover:text-white hover:bg-black/[0.03] dark:hover:bg-white/[0.04]'
                }`}
              >
                {active && (
                  <motion.div
                    layoutId="desktopNavHighlight"
                    transition={{ type: 'spring', stiffness: 460, damping: 36 }}
                    className="absolute inset-0 rounded-xl bg-[#EEF2F7] dark:bg-white/[0.08] -z-10"
                  />
                )}
                <span className="flex items-center gap-2.5">
                  <Icon
                    className={`w-[17px] h-[17px] shrink-0 ${
                      active ? 'text-[#1A73E8] dark:text-[#60A5FA]' : ''
                    }`}
                  />
                  <span className="truncate">{item.label}</span>
                </span>
                {item.badge !== undefined && item.badge > 0 && (
                  <span className="min-w-[18px] h-[18px] px-1 rounded-md bg-[#1A73E8] text-white text-[10px] font-mono font-semibold tabular-nums flex items-center justify-center">
                    {item.badge}
                  </span>
                )}
              </button>
            );
          })}
          {activeTab === 'admin' && (
            <div className="pt-3 mt-3 border-t border-black/[0.06] dark:border-white/[0.07]">
              <button
                type="button"
                onClick={() => onSelectTab('admin')}
                className="relative w-full flex items-center justify-between px-3 py-2 rounded-xl text-[13px] transition-colors min-h-[40px] text-[#0F172A] dark:text-white font-semibold bg-[#EEF2F7] dark:bg-white/[0.08]"
              >
                <span className="flex items-center gap-2.5">
                  <ShieldCheck className="w-[17px] h-[17px] shrink-0 text-[#1A73E8] dark:text-[#60A5FA]" />
                  <span className="truncate">{t.adminAccessBtn}</span>
                </span>
              </button>
            </div>
          )}
        </nav>

        <div className="px-4 py-3 border-t border-black/[0.06] dark:border-white/[0.07]">
          <div className="flex items-center justify-between text-[11px] text-[#64748B] dark:text-[#94A3B8]">
            <span className="flex items-center gap-1.5">
              {offlineMode ? (
                <WifiOff className="w-3.5 h-3.5" />
              ) : (
                <Wifi className="w-3.5 h-3.5 text-[#16A34A]" />
              )}
              <span>{offlineMode ? t.offlineLabel : t.onlineLabel}</span>
            </span>
            <span className="font-mono tabular-nums">{lastSyncAt}</span>
          </div>
        </div>
      </aside>

      {/* Main Column (Frameless, Pull Down Anywhere to Refresh) */}
      <div className="flex-1 flex flex-col min-w-0 relative">
        {/* Pull-to-Refresh Indicator */}
        <AnimatePresence>
          {indicatorVisible && (
            <motion.div
              initial={{ opacity: 0, y: -20, scale: 0.94 }}
              animate={{
                opacity: isSyncing ? 1 : Math.min(1, pullProgress * 1.15),
                y: isSyncing ? 12 : Math.max(4, pullY * 0.45),
                scale: 1,
              }}
              exit={{ opacity: 0, y: -16, scale: 0.94 }}
              transition={{ duration: 0.15 }}
              className="fixed top-2 inset-x-0 z-40 flex justify-center pointer-events-none no-print"
            >
              <div className="px-3 py-1.5 rounded-full bg-white/95 dark:bg-[#161B26]/95 backdrop-blur-md border border-black/[0.08] dark:border-white/[0.1] shadow-md flex items-center gap-2 text-[11px] font-medium text-[#0F172A] dark:text-white">
                <RefreshCw
                  className={`w-3.5 h-3.5 text-[#1A73E8] dark:text-[#60A5FA] ${
                    isSyncing ? 'animate-spin' : ''
                  }`}
                  style={
                    isSyncing
                      ? undefined
                      : { transform: `rotate(${Math.round(pullProgress * 220)}deg)` }
                  }
                />
                <span>
                  {isSyncing
                    ? tr(lang, 'Actualisation…', 'Refreshing…', 'جاري التحديث…')
                    : pullReady
                    ? tr(lang, 'Relâcher pour actualiser', 'Release to refresh', 'اترك للتحديث')
                    : tr(lang, 'Tirer pour actualiser', 'Pull to refresh', 'اسحب للأسفل للتحديث')}
                </span>
              </div>
            </motion.div>
          )}
        </AnimatePresence>

        {offlineMode && (
          <div className="bg-[#EEF2F7] dark:bg-[#141923] border-b border-black/[0.06] dark:border-white/[0.07] px-4 py-2 text-xs text-[#475569] dark:text-[#CBD5E1] flex items-center gap-2 no-print">
            <WifiOff className="w-3.5 h-3.5 shrink-0" />
            <span>
              {t.offlineBannerPrefix} {lastSyncAt}
            </span>
          </div>
        )}

        <main
          className="flex-1 w-full max-w-5xl mx-auto px-4 sm:px-6 pt-5 lg:py-7 pb-24 lg:pb-10 transition-transform duration-150"
          style={{
            transform:
              pullY > 0 && !isSyncing ? `translateY(${Math.round(pullY * 0.45)}px)` : undefined,
          }}
        >
          {activeTab === 'admin' && (
            <div className="lg:hidden mb-3 flex items-center justify-between">
              <button
                type="button"
                onClick={() => onSelectTab('today')}
                className="min-h-[36px] px-3 rounded-xl bg-white dark:bg-[#11151D] border border-black/[0.08] dark:border-white/[0.08] text-xs font-medium text-[#334155] dark:text-[#CBD5E1] inline-flex items-center gap-1.5 whitespace-nowrap"
              >
                <ChevronLeft className="w-3.5 h-3.5 rtl:rotate-180" />
                <span>{tr(lang, 'Espace étudiant', 'Student view', 'فضاء الطالب')}</span>
              </button>
            </div>
          )}
          <AnimatePresence mode="wait">
            <motion.div
              key={activeTab}
              initial={{ opacity: 0, y: 8 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -4 }}
              transition={{ duration: 0.18, ease: [0.16, 1, 0.3, 1] }}
            >
              {children}
            </motion.div>
          </AnimatePresence>
        </main>
      </div>

      {/* Native iOS-Style Mobile Bottom Tab Bar */}
      <nav
        aria-label="Navigation principale mobile"
        className="lg:hidden fixed bottom-0 left-0 right-0 z-40 h-[60px] bg-white/90 dark:bg-[#0E1219]/90 backdrop-blur-xl border-t border-black/[0.07] dark:border-white/[0.08] grid grid-cols-5 px-1 no-print"
      >
        {navItems.map((item) => {
          const Icon = item.icon;
          const active = activeTab === item.id;
          return (
            <button
              key={item.id}
              type="button"
              onClick={() => onSelectTab(item.id)}
              className={`relative flex flex-col items-center justify-center min-h-[44px] transition-colors ${
                active
                  ? 'text-[#1A73E8] dark:text-[#60A5FA]'
                  : 'text-[#64748B] dark:text-[#94A3B8]'
              }`}
            >
              <div className="relative">
                <Icon className="w-[20px] h-[20px]" />
                {item.badge !== undefined && item.badge > 0 && (
                  <span className="absolute -top-1 -end-2 min-w-[14px] h-[14px] px-1 rounded-full bg-[#1A73E8] text-white text-[9px] font-mono font-bold tabular-nums flex items-center justify-center">
                    {item.badge}
                  </span>
                )}
              </div>
              <span
                className={`text-[10px] tracking-tight mt-1 truncate max-w-[74px] ${
                  active ? 'font-semibold' : 'font-medium'
                }`}
              >
                {item.label}
              </span>
            </button>
          );
        })}
      </nav>

      {/* Subtle Toast */}
      <AnimatePresence>
        {toast && (
          <motion.div
            initial={{ opacity: 0, y: 12, scale: 0.98 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={{ opacity: 0, y: 8, scale: 0.98 }}
            transition={{ duration: 0.16 }}
            className="fixed bottom-20 lg:bottom-6 right-4 left-4 sm:left-auto sm:max-w-sm z-50 no-print"
          >
            <div
              className={`px-3.5 py-2.5 rounded-xl shadow-lg border flex items-center justify-between gap-3 text-xs font-medium ${
                toast.tone === 'error'
                  ? 'bg-[#FEF2F2] dark:bg-[#450A0A] border-[#FECACA] dark:border-[#991B1B] text-[#991B1B] dark:text-[#FCA5A5]'
                  : toast.tone === 'success'
                  ? 'bg-[#F0FDF4] dark:bg-[#052E16] border-[#BBF7D0] dark:border-[#166534] text-[#166534] dark:text-[#86EFAC]'
                  : 'bg-[#0F172A] dark:bg-[#1E293B] border-white/10 text-white'
              }`}
            >
              <span>{toast.text}</span>
              <button type="button" onClick={dismissToast} className="p-1 rounded-md hover:bg-black/10 dark:hover:bg-white/10">
                <X className="w-3.5 h-3.5" />
              </button>
            </div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
};
