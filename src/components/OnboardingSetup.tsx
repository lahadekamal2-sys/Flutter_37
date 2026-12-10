import React, { useEffect, useRef, useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import { ArrowRight, Check, ChevronDown, Languages, WifiOff } from 'lucide-react';
import { useFso } from '../context/FsoContext';
import { FSO_GATE_IMAGE } from '../data/fsoSeed';
import { getFiliereDeptLabel, getFiliereLabel, tr } from '../data/i18n';
import { AppLanguage, FiliereCode, GroupeCode, SemestreCode } from '../types/fso';
import { FsoCrestMark } from './FsoCrestMark';

interface OnboardingSetupProps {
  onEnter?: () => void;
  onOpenAdmin?: () => void;
}

type OpenDropdown = 'filiere' | 'semestre' | 'groupe' | null;

export const OnboardingSetup: React.FC<OnboardingSetupProps> = ({ onEnter, onOpenAdmin }) => {
  const {
    prefs,
    t,
    offlineMode,
    lastSyncAt,
    filieres,
    semestres,
    groupes,
    completeOnboarding,
    updatePrefs,
  } = useFso();

  const [filiere, setFiliere] = useState<FiliereCode>(prefs.filiere);
  const [semestre, setSemestre] = useState<SemestreCode>(prefs.semestre);
  const [groupe, setGroupe] = useState<GroupeCode>(prefs.groupe);
  const [rememberProfile, setRememberProfile] = useState<boolean>(Boolean(prefs.rememberProfile));
  const [imgError, setImgError] = useState(false);
  const [openMenu, setOpenMenu] = useState<OpenDropdown>(null);
  const [langMenuOpen, setLangMenuOpen] = useState(false);

  const menuContainerRef = useRef<HTMLDivElement>(null);
  const langMenuRef = useRef<HTMLDivElement>(null);
  const crestTapCountRef = useRef(0);
  const crestTapTimerRef = useRef<number | null>(null);
  const crestHoldTimerRef = useRef<number | null>(null);
  const lang = prefs.language;

  const handleSecretCrestTap = () => {
    if (!onOpenAdmin) return;
    crestTapCountRef.current += 1;
    if (crestTapTimerRef.current) window.clearTimeout(crestTapTimerRef.current);
    if (crestTapCountRef.current >= 5) {
      crestTapCountRef.current = 0;
      onOpenAdmin();
      return;
    }
    crestTapTimerRef.current = window.setTimeout(() => {
      crestTapCountRef.current = 0;
    }, 2400);
  };

  const startSecretCrestHold = () => {
    if (!onOpenAdmin) return;
    if (crestHoldTimerRef.current) window.clearTimeout(crestHoldTimerRef.current);
    crestHoldTimerRef.current = window.setTimeout(() => {
      crestTapCountRef.current = 0;
      onOpenAdmin();
    }, 700);
  };

  const cancelSecretCrestHold = () => {
    if (crestHoldTimerRef.current) {
      window.clearTimeout(crestHoldTimerRef.current);
      crestHoldTimerRef.current = null;
    }
  };

  useEffect(() => {
    if (!filieres.some((f) => f.code === filiere) && filieres[0]) {
      setFiliere(filieres[0].code);
    }
  }, [filieres, filiere]);

  useEffect(() => {
    if (!semestres.includes(semestre) && semestres[0]) {
      setSemestre(semestres[0]);
    }
  }, [semestres, semestre]);

  useEffect(() => {
    if (!groupes.includes(groupe) && groupes[0]) {
      setGroupe(groupes[0]);
    }
  }, [groupes, groupe]);

  const selectedFiliereInfo = filieres.find((f) => f.code === filiere);

  useEffect(() => {
    if (!openMenu && !langMenuOpen) return;

    const handlePointerDown = (e: PointerEvent) => {
      if (openMenu && menuContainerRef.current && !menuContainerRef.current.contains(e.target as Node)) {
        setOpenMenu(null);
      }
      if (langMenuOpen && langMenuRef.current && !langMenuRef.current.contains(e.target as Node)) {
        setLangMenuOpen(false);
      }
    };
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setOpenMenu(null);
        setLangMenuOpen(false);
      }
    };

    document.addEventListener('pointerdown', handlePointerDown);
    document.addEventListener('keydown', handleKeyDown);
    return () => {
      document.removeEventListener('pointerdown', handlePointerDown);
      document.removeEventListener('keydown', handleKeyDown);
    };
  }, [openMenu, langMenuOpen]);

  return (
    <div className="relative min-h-screen bg-[#F5F6F8] dark:bg-[#090B0F] text-[#0F172A] dark:text-[#F1F5F9] overflow-x-hidden flex flex-col">
      {/* Top Edge-to-Edge Campus Atmosphere Dissolved Into Canvas */}
      <div className="relative isolate w-full">
        {/* Blended Language Switcher */}
        <div ref={langMenuRef} className="absolute top-4 end-4 sm:top-5 sm:end-6 z-30">
          <button
            type="button"
            onClick={() => setLangMenuOpen((v) => !v)}
            aria-haspopup="menu"
            aria-expanded={langMenuOpen}
            aria-label={t.languageLabel}
            className={`h-9 px-2.5 rounded-xl backdrop-blur-md border flex items-center gap-1.5 text-xs font-medium transition-colors shadow-2xs ${
              langMenuOpen
                ? 'bg-white/95 dark:bg-[#11151D]/95 border-[#1A73E8] text-[#1A73E8] dark:text-[#60A5FA]'
                : 'bg-white/82 dark:bg-[#11151D]/80 border-black/[0.08] dark:border-white/[0.1] text-[#0F172A] dark:text-[#E2E8F0] hover:bg-white dark:hover:bg-[#11151D]'
            }`}
          >
            <Languages className="w-4 h-4 text-[#1A73E8] dark:text-[#60A5FA]" />
            <span className="font-mono text-[11px] font-semibold uppercase">{prefs.language}</span>
          </button>

          <AnimatePresence>
            {langMenuOpen && (
              <motion.div
                role="menu"
                initial={{ opacity: 0, y: -4, scale: 0.97 }}
                animate={{ opacity: 1, y: 0, scale: 1 }}
                exit={{ opacity: 0, y: -4, scale: 0.97 }}
                transition={{ duration: 0.14, ease: [0.16, 1, 0.3, 1] }}
                className="absolute end-0 mt-1.5 w-36 rounded-xl bg-white/94 dark:bg-[#161B26]/94 backdrop-blur-2xl border border-black/[0.07] dark:border-white/[0.1] shadow-lg p-1 z-40"
              >
                {(
                  [
                    { id: 'fr', label: 'Français', code: 'FR' },
                    { id: 'en', label: 'English', code: 'EN' },
                    { id: 'ar', label: 'العربية', code: 'AR' },
                  ] as { id: AppLanguage; label: string; code: string }[]
                ).map((item) => {
                  const active = prefs.language === item.id;
                  return (
                    <button
                      key={item.id}
                      type="button"
                      role="menuitemradio"
                      aria-checked={active}
                      onClick={() => {
                        updatePrefs({ language: item.id });
                        setLangMenuOpen(false);
                      }}
                      className={`w-full px-2.5 py-2 rounded-lg flex items-center justify-between gap-2 text-xs transition-colors ${
                        active
                          ? 'bg-black/[0.05] dark:bg-white/[0.08] text-[#1A73E8] dark:text-[#60A5FA] font-semibold'
                          : 'text-[#0F172A] dark:text-[#F1F5F9] hover:bg-black/[0.04] dark:hover:bg-white/[0.05] font-medium'
                      }`}
                    >
                      <span className="flex items-center gap-2">
                        <span className="font-mono text-[10px] text-[#64748B] dark:text-[#94A3B8]">
                          {item.code}
                        </span>
                        <span>{item.label}</span>
                      </span>
                      {active && <Check className="w-3.5 h-3.5 shrink-0" />}
                    </button>
                  );
                })}
              </motion.div>
            )}
          </AnimatePresence>
        </div>
        <div
          aria-hidden="true"
          className="absolute inset-x-0 top-0 h-[250px] sm:h-[290px] pointer-events-none select-none overflow-hidden"
        >
          {!imgError && (
            <img
              src={FSO_GATE_IMAGE}
              alt=""
              referrerPolicy="no-referrer"
              onError={() => setImgError(true)}
              style={{
                WebkitMaskImage:
                  'linear-gradient(to bottom, rgba(0,0,0,1) 0%, rgba(0,0,0,0.88) 44%, transparent 88%)',
                maskImage:
                  'linear-gradient(to bottom, rgba(0,0,0,1) 0%, rgba(0,0,0,0.88) 44%, transparent 88%)',
              }}
              className="w-full h-full object-cover object-[50%_24%] saturate-[1.18] contrast-[1.06] opacity-100 dark:opacity-80 scale-[1.01]"
            />
          )}
          <div className="absolute inset-0 bg-gradient-to-b from-transparent via-[#F5F6F8]/72 via-54% to-[#F5F6F8] to-88% dark:from-transparent dark:via-[#090B0F]/76 dark:via-54% dark:to-[#090B0F] dark:to-88%" />
        </div>

        {/* Top Crest & Welcome Typography */}
        <motion.div
          initial={{ opacity: 0, y: 12 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.34, ease: [0.16, 1, 0.3, 1] }}
          className="relative z-10 max-w-lg w-full mx-auto px-4 sm:px-6 pt-9 sm:pt-12 pb-5 text-center"
        >
          <div className="flex justify-center">
            <div
              onClick={handleSecretCrestTap}
              onPointerDown={startSecretCrestHold}
              onPointerUp={cancelSecretCrestHold}
              onPointerLeave={cancelSecretCrestHold}
              onPointerCancel={cancelSecretCrestHold}
              style={{ touchAction: 'manipulation', WebkitTapHighlightColor: 'transparent' }}
              className="select-none cursor-default"
            >
              <FsoCrestMark size="xl" />
            </div>
          </div>

          <p className="text-xs font-medium text-[#475569] dark:text-[#94A3B8] mt-10 sm:mt-12">
            {t.facultySubtitle}
          </p>
          <h1 className="font-display font-bold text-[22px] sm:text-[26px] leading-[1.22] tracking-tight text-balance text-[#0F172A] dark:text-white mt-1.5">
            {t.onboardingTitle}
          </h1>
          <p className="text-[13px] sm:text-sm font-normal text-[#475569] dark:text-[#CBD5E1] mt-2 max-w-md mx-auto leading-relaxed">
            {t.onboardingSubtitle}
          </p>
        </motion.div>
      </div>

      {/* Seamless Blended Selection Menu + Balanced Mobile Footer */}
      <motion.div
        ref={menuContainerRef}
        initial={{ opacity: 0, y: 10 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.32, delay: 0.06, ease: [0.16, 1, 0.3, 1] }}
        className="relative z-20 flex-1 max-w-lg w-full mx-auto px-4 sm:px-6 pt-1 pb-10 sm:pb-12 flex flex-col justify-start gap-6"
      >
        <div className="space-y-4">
          {offlineMode && (
            <div className="px-3.5 py-2 rounded-xl bg-black/[0.04] dark:bg-white/[0.05] text-xs text-[#475569] dark:text-[#CBD5E1] flex items-center gap-2">
              <WifiOff className="w-3.5 h-3.5 shrink-0" />
              <span>
                {t.offlineBannerPrefix} {lastSyncAt}
              </span>
            </div>
          )}

          {/* Unified Hairline-Divided Menu Frame */}
          <div className="rounded-2xl bg-white/90 dark:bg-[#11151D]/90 backdrop-blur-xl border border-black/[0.06] dark:border-white/[0.08] shadow-[0_8px_24px_rgba(15,23,42,0.035)] dark:shadow-none divide-y divide-black/[0.05] dark:divide-white/[0.06]">
          {/* Row 1: Filière */}
          <div className="relative">
            <button
              type="button"
              aria-haspopup="listbox"
              aria-expanded={openMenu === 'filiere'}
              onClick={() => setOpenMenu((cur) => (cur === 'filiere' ? null : 'filiere'))}
              className="w-full px-4 py-3.5 text-start flex items-center justify-between gap-3 rounded-t-2xl hover:bg-black/[0.02] dark:hover:bg-white/[0.025] transition-colors"
            >
              <div className="min-w-0">
                <div className="text-[11px] font-medium text-[#64748B] dark:text-[#94A3B8]">
                  {t.stepFiliere}
                </div>
                <div className="flex items-center gap-2 text-sm font-medium truncate mt-0.5">
                  <span className="font-display font-bold text-[#1A73E8] dark:text-[#60A5FA] shrink-0">
                    {filiere}
                  </span>
                  <span className="text-[#94A3B8]" aria-hidden="true">
                    ·
                  </span>
                  <span className="truncate text-[#0F172A] dark:text-white">
                    {selectedFiliereInfo ? getFiliereLabel(selectedFiliereInfo, lang) : filiere}
                  </span>
                </div>
                {selectedFiliereInfo && (
                  <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] truncate mt-0.5">
                    {getFiliereDeptLabel(selectedFiliereInfo, lang)}
                  </div>
                )}
              </div>

              <ChevronDown
                className={`w-4 h-4 text-[#64748B] shrink-0 transition-transform duration-200 ${
                  openMenu === 'filiere' ? 'rotate-180 text-[#1A73E8]' : ''
                }`}
              />
            </button>

            <AnimatePresence>
              {openMenu === 'filiere' && (
                <motion.div
                  role="listbox"
                  initial={{ opacity: 0, y: -4, scale: 0.985 }}
                  animate={{ opacity: 1, y: 0, scale: 1 }}
                  exit={{ opacity: 0, y: -4, scale: 0.985 }}
                  transition={{ duration: 0.14, ease: [0.16, 1, 0.3, 1] }}
                  className="absolute z-40 mt-1.5 inset-x-0 rounded-2xl bg-white/92 dark:bg-[#141923]/92 backdrop-blur-2xl border border-black/[0.06] dark:border-white/[0.08] shadow-[0_14px_34px_rgba(15,23,42,0.08)] dark:shadow-[0_14px_34px_rgba(0,0,0,0.45)] p-1 max-h-72 overflow-y-auto"
                >
                  {filieres.map((f) => {
                    const active = f.code === filiere;
                    return (
                      <button
                        key={f.code}
                        type="button"
                        role="option"
                        aria-selected={active}
                        onClick={() => {
                          setFiliere(f.code);
                          setOpenMenu(null);
                        }}
                        className={`w-full text-start px-3 py-2.5 rounded-xl flex items-center justify-between gap-3 transition-colors ${
                          active
                            ? 'bg-black/[0.05] dark:bg-white/[0.08]'
                            : 'hover:bg-black/[0.03] dark:hover:bg-white/[0.04]'
                        }`}
                      >
                        <div className="min-w-0">
                          <div className="flex items-center gap-2 text-sm">
                            <span
                              className={`font-display font-bold shrink-0 ${
                                active
                                  ? 'text-[#1A73E8] dark:text-[#60A5FA]'
                                  : 'text-[#0F172A] dark:text-white'
                              }`}
                            >
                              {f.code}
                            </span>
                            <span className="truncate font-medium">
                              {getFiliereLabel(f, lang)}
                            </span>
                          </div>
                          <div className="text-[11px] text-[#64748B] dark:text-[#94A3B8] truncate mt-0.5">
                            {getFiliereDeptLabel(f, lang)}
                          </div>
                        </div>
                        {active && (
                          <Check className="w-4 h-4 text-[#1A73E8] dark:text-[#60A5FA] shrink-0" />
                        )}
                      </button>
                    );
                  })}
                </motion.div>
              )}
            </AnimatePresence>
          </div>

          {/* Row 2: Semestre & Groupe side-by-side */}
          <div className="grid grid-cols-2 divide-x divide-black/[0.05] dark:divide-white/[0.06]">
            {/* Semestre */}
            <div className="relative">
              <button
                type="button"
                aria-haspopup="listbox"
                aria-expanded={openMenu === 'semestre'}
                onClick={() => setOpenMenu((cur) => (cur === 'semestre' ? null : 'semestre'))}
                className="w-full px-4 py-3 text-start flex items-center justify-between gap-2 rounded-es-2xl hover:bg-black/[0.02] dark:hover:bg-white/[0.025] transition-colors"
              >
                <div>
                  <div className="text-[11px] font-medium text-[#64748B] dark:text-[#94A3B8]">
                    {t.stepSemestre}
                  </div>
                  <div className="font-mono font-semibold text-sm text-[#0F172A] dark:text-white mt-0.5">
                    {semestre}
                  </div>
                </div>
                <ChevronDown
                  className={`w-4 h-4 text-[#64748B] shrink-0 transition-transform duration-200 ${
                    openMenu === 'semestre' ? 'rotate-180 text-[#1A73E8]' : ''
                  }`}
                />
              </button>

              <AnimatePresence>
                {openMenu === 'semestre' && (
                  <motion.div
                    role="listbox"
                    initial={{ opacity: 0, y: -4, scale: 0.985 }}
                    animate={{ opacity: 1, y: 0, scale: 1 }}
                    exit={{ opacity: 0, y: -4, scale: 0.985 }}
                    transition={{ duration: 0.14, ease: [0.16, 1, 0.3, 1] }}
                    className="absolute z-40 mt-1.5 inset-x-0 rounded-2xl bg-white/92 dark:bg-[#141923]/92 backdrop-blur-2xl border border-black/[0.06] dark:border-white/[0.08] shadow-[0_14px_34px_rgba(15,23,42,0.08)] dark:shadow-[0_14px_34px_rgba(0,0,0,0.45)] p-1 max-h-60 overflow-y-auto"
                  >
                    {semestres.map((s) => {
                      const active = s === semestre;
                      return (
                        <button
                          key={s}
                          type="button"
                          role="option"
                          aria-selected={active}
                          onClick={() => {
                            setSemestre(s);
                            setOpenMenu(null);
                          }}
                          className={`w-full min-h-[38px] px-3 rounded-xl flex items-center justify-between text-sm font-mono font-semibold transition-colors ${
                            active
                              ? 'bg-black/[0.05] dark:bg-white/[0.08] text-[#1A73E8] dark:text-[#60A5FA]'
                              : 'hover:bg-black/[0.03] dark:hover:bg-white/[0.04]'
                          }`}
                        >
                          <span>{s}</span>
                          {active && (
                            <Check className="w-4 h-4 text-[#1A73E8] dark:text-[#60A5FA]" />
                          )}
                        </button>
                      );
                    })}
                  </motion.div>
                )}
              </AnimatePresence>
            </div>

            {/* Groupe */}
            <div className="relative">
              <button
                type="button"
                aria-haspopup="listbox"
                aria-expanded={openMenu === 'groupe'}
                onClick={() => setOpenMenu((cur) => (cur === 'groupe' ? null : 'groupe'))}
                className="w-full px-4 py-3 text-start flex items-center justify-between gap-2 rounded-ee-2xl hover:bg-black/[0.02] dark:hover:bg-white/[0.025] transition-colors"
              >
                <div>
                  <div className="text-[11px] font-medium text-[#64748B] dark:text-[#94A3B8]">
                    {t.stepGroupe}
                  </div>
                  <div className="font-mono font-semibold text-sm text-[#0F172A] dark:text-white mt-0.5">
                    {groupe}
                  </div>
                </div>
                <ChevronDown
                  className={`w-4 h-4 text-[#64748B] shrink-0 transition-transform duration-200 ${
                    openMenu === 'groupe' ? 'rotate-180 text-[#1A73E8]' : ''
                  }`}
                />
              </button>

              <AnimatePresence>
                {openMenu === 'groupe' && (
                  <motion.div
                    role="listbox"
                    initial={{ opacity: 0, y: -4, scale: 0.985 }}
                    animate={{ opacity: 1, y: 0, scale: 1 }}
                    exit={{ opacity: 0, y: -4, scale: 0.985 }}
                    transition={{ duration: 0.14, ease: [0.16, 1, 0.3, 1] }}
                    className="absolute z-40 mt-1.5 inset-x-0 rounded-2xl bg-white/92 dark:bg-[#141923]/92 backdrop-blur-2xl border border-black/[0.06] dark:border-white/[0.08] shadow-[0_14px_34px_rgba(15,23,42,0.08)] dark:shadow-[0_14px_34px_rgba(0,0,0,0.45)] p-1"
                  >
                    {groupes.map((g) => {
                      const active = g === groupe;
                      return (
                        <button
                          key={g}
                          type="button"
                          role="option"
                          aria-selected={active}
                          onClick={() => {
                            setGroupe(g);
                            setOpenMenu(null);
                          }}
                          className={`w-full min-h-[38px] px-3 rounded-xl flex items-center justify-between text-sm font-mono font-semibold transition-colors ${
                            active
                              ? 'bg-black/[0.05] dark:bg-white/[0.08] text-[#1A73E8] dark:text-[#60A5FA]'
                              : 'hover:bg-black/[0.03] dark:hover:bg-white/[0.04]'
                          }`}
                        >
                          <span>{g}</span>
                          {active && (
                            <Check className="w-4 h-4 text-[#1A73E8] dark:text-[#60A5FA]" />
                          )}
                        </button>
                      );
                    })}
                  </motion.div>
                )}
              </AnimatePresence>
            </div>
          </div>
          </div>
        </div>

        <div className="flex flex-col items-center gap-3.5 pt-2">
          <label className="inline-flex items-center gap-2.5 px-1 cursor-pointer select-none group">
            <button
              type="button"
              role="checkbox"
              aria-checked={rememberProfile}
              onClick={() => setRememberProfile((v) => !v)}
              className={`w-[18px] h-[18px] rounded-[5px] border flex items-center justify-center transition-colors shrink-0 ${
                rememberProfile
                  ? 'bg-[#1A73E8] border-[#1A73E8] text-white'
                  : 'bg-white/80 dark:bg-[#11151D]/80 border-black/20 dark:border-white/25 group-hover:border-[#1A73E8]'
              }`}
            >
              {rememberProfile && <Check className="w-3 h-3 stroke-[3]" />}
            </button>
            <span className="text-xs font-medium text-[#475569] dark:text-[#CBD5E1]">
              {tr(lang, 'Mémoriser mon profil', 'Remember my profile', 'حفظ ملفي')}
            </span>
          </label>

          <motion.button
            whileTap={{ scale: 0.98 }}
            type="button"
            onClick={() => {
              completeOnboarding(filiere, semestre, groupe, rememberProfile);
              onEnter?.();
            }}
            className="min-h-[46px] px-7 rounded-xl bg-[#1A73E8] hover:bg-[#1557B0] text-white font-display font-semibold text-sm inline-flex items-center justify-center gap-2 transition-colors shadow-sm shadow-[#1A73E8]/18 whitespace-nowrap"
          >
            <span>{t.onboardingCta}</span>
            <ArrowRight className="w-4 h-4 rtl:rotate-180" />
          </motion.button>
        </div>
      </motion.div>
    </div>
  );
};
