/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

import React, { useEffect, useState } from 'react';
import { AnimatePresence, motion } from 'motion/react';
import { AdminView } from './components/AdminView';
import { AlertsView } from './components/AlertsView';
import { FsoShell, FsoTab } from './components/FsoShell';
import { OnboardingSetup } from './components/OnboardingSetup';
import { ProfileView } from './components/ProfileView';
import { SessionDetailSheet } from './components/SessionDetailSheet';
import { SettingsView } from './components/SettingsView';
import { TodayView } from './components/TodayView';
import { WeekCalendarView } from './components/WeekCalendarView';
import { FsoStoreProvider, useFso } from './context/FsoContext';
import { FsoSession } from './types/fso';

const UMP_LETTERS = ['U', 'M', 'P'] as const;

const FsoSplashIntro: React.FC<{ onDone: () => void }> = ({ onDone }) => {
  useEffect(() => {
    const timer = setTimeout(onDone, 3300);
    return () => clearTimeout(timer);
  }, [onDone]);

  return (
    <motion.div
      initial={{ opacity: 1 }}
      exit={{ opacity: 0 }}
      transition={{ duration: 0.45, ease: [0.16, 1, 0.3, 1] }}
      onClick={onDone}
      className="fixed inset-0 z-50 bg-white flex flex-col items-center justify-center px-6 cursor-pointer overflow-hidden select-none"
    >
      <div className="relative flex flex-col items-center justify-center text-center">
        {/* Large Black Graduation Cap Tossed Upward & Settling Above Center */}
        <motion.div
          initial={{ y: 220, scale: 0.7, rotate: -20, opacity: 0 }}
          animate={{
            y: [220, -96, -34],
            scale: [0.7, 1.14, 1],
            rotate: [-20, 10, 0],
            opacity: [0, 1, 1],
          }}
          transition={{
            duration: 1.35,
            times: [0, 0.56, 1],
            ease: [0.22, 1, 0.36, 1],
          }}
          className="flex items-center justify-center"
        >
          <svg
            viewBox="0 0 64 64"
            className="w-24 h-24 sm:w-28 sm:h-28 drop-shadow-[0_12px_20px_rgba(0,0,0,0.16)]"
            aria-label="Chapeau universitaire"
          >
            <polygon points="32,11 5,24 32,37 59,24" fill="#18181B" />
            <path
              d="M16 30.5V43C16 47.6 23.2 51.5 32 51.5C40.8 51.5 48 47.6 48 43V30.5L32 38L16 30.5Z"
              fill="#09090B"
            />
            <path
              d="M53 26.8V42"
              stroke="#EAB308"
              strokeWidth="2.8"
              strokeLinecap="round"
            />
            <circle cx="53" cy="44.2" r="3.2" fill="#EAB308" />
            <circle cx="32" cy="24" r="2.3" fill="#52525B" />
          </svg>
        </motion.div>

        {/* Kinetic "UMP" Reveal Below Cap */}
        <motion.div
          initial={{ letterSpacing: '0.22em' }}
          animate={{ letterSpacing: '-0.03em' }}
          transition={{ duration: 1.0, delay: 0.9, ease: [0.16, 1, 0.3, 1] }}
          className="flex items-center justify-center"
          aria-label="UMP"
        >
          {UMP_LETTERS.map((char, idx) => (
            <motion.span
              key={char}
              initial={{ opacity: 0, y: 24, scale: 0.88, filter: 'blur(8px)' }}
              animate={{ opacity: 1, y: 0, scale: 1, filter: 'blur(0px)' }}
              transition={{
                duration: 0.68,
                delay: 1.05 + idx * 0.11,
                ease: [0.16, 1, 0.3, 1],
              }}
              className="font-display font-extrabold text-6xl sm:text-7xl text-[#09090B] leading-none inline-block"
            >
              {char}
            </motion.span>
          ))}
        </motion.div>

        <motion.div
          initial={{ scaleX: 0, opacity: 0 }}
          animate={{ scaleX: 1, opacity: 1 }}
          transition={{ duration: 0.65, delay: 1.45, ease: [0.16, 1, 0.3, 1] }}
          className="mt-3 h-1 w-14 rounded-full bg-[#1A73E8] origin-center"
        />
      </div>
    </motion.div>
  );
};

const FsoAppRouter: React.FC = () => {
  const { prefs } = useFso();
  const [showIntro, setShowIntro] = useState(true);
  const [hasEnteredApp, setHasEnteredApp] = useState<boolean>(() =>
    Boolean(prefs.hasCompletedSetup && prefs.rememberProfile),
  );
  const [activeTab, setActiveTab] = useState<FsoTab>('today');
  const [selectedSession, setSelectedSession] = useState<FsoSession | null>(null);
  const [searchQuery, setSearchQuery] = useState('');
  const [searchOpenInPlanning, setSearchOpenInPlanning] = useState(false);

  // Desktop discreet keyboard shortcut (Ctrl+Shift+A / Cmd+Shift+A) for Administration
  useEffect(() => {
    const onKeyDown = (e: KeyboardEvent) => {
      if ((e.ctrlKey || e.metaKey) && e.shiftKey && e.key.toLowerCase() === 'a') {
        e.preventDefault();
        setShowIntro(false);
        setHasEnteredApp(true);
        setActiveTab('admin');
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, []);

  const showWelcomeGate = !hasEnteredApp || !prefs.hasCompletedSetup;

  return (
    <>
      <AnimatePresence mode="wait">
        {showIntro ? (
          <FsoSplashIntro key="splash" onDone={() => setShowIntro(false)} />
        ) : showWelcomeGate ? (
          <OnboardingSetup
            key="welcome"
            onEnter={() => setHasEnteredApp(true)}
            onOpenAdmin={() => {
              setHasEnteredApp(true);
              setActiveTab('admin');
            }}
          />
        ) : (
          <FsoShell
            key="shell"
            activeTab={activeTab}
            onSelectTab={setActiveTab}
            onOpenAdmin={() => setActiveTab('admin')}
          >
            {activeTab === 'today' && <TodayView onOpenSession={setSelectedSession} />}
            {activeTab === 'week' && (
              <WeekCalendarView
                onOpenSession={setSelectedSession}
                searchOpen={searchOpenInPlanning}
                onToggleSearch={setSearchOpenInPlanning}
                searchQuery={searchQuery}
                onSearchQueryChange={setSearchQuery}
              />
            )}
            {activeTab === 'alerts' && <AlertsView onOpenSession={setSelectedSession} />}
            {activeTab === 'profile' && <ProfileView onOpenAdmin={() => setActiveTab('admin')} />}
            {activeTab === 'settings' && <SettingsView />}
            {activeTab === 'admin' && (
              <AdminView
                onExit={() => {
                  if (!prefs.hasCompletedSetup) {
                    setHasEnteredApp(false);
                  }
                  setActiveTab('today');
                }}
              />
            )}

            <AnimatePresence>
              {selectedSession && (
                <SessionDetailSheet
                  session={selectedSession}
                  onClose={() => setSelectedSession(null)}
                  onFilterByTeacher={(teacher) => {
                    setSearchQuery(teacher);
                    setSearchOpenInPlanning(true);
                    setActiveTab('week');
                  }}
                />
              )}
            </AnimatePresence>
          </FsoShell>
        )}
      </AnimatePresence>
    </>
  );
};

export default function App() {
  return (
    <FsoStoreProvider>
      <FsoAppRouter />
    </FsoStoreProvider>
  );
}
