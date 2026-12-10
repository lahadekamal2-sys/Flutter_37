import React, { useState } from 'react';
import { GraduationCap } from 'lucide-react';
import { FSO_CREST_LOGO } from '../data/fsoSeed';

interface FsoCrestMarkProps {
  size?: 'sm' | 'md' | 'lg' | 'xl';
  variant?: 'blended' | 'framed';
  className?: string;
}

const SIZE_CLASSES: Record<NonNullable<FsoCrestMarkProps['size']>, string> = {
  sm: 'w-8 h-8',
  md: 'w-10 h-10',
  lg: 'w-14 h-14',
  xl: 'w-20 h-20',
};

const FRAMED_RADIUS: Record<NonNullable<FsoCrestMarkProps['size']>, string> = {
  sm: 'rounded-[10px]',
  md: 'rounded-xl',
  lg: 'rounded-2xl',
  xl: 'rounded-3xl',
};

const OCTAGON_CLIP =
  'polygon(34.8% 12.8%, 65.2% 12.8%, 86.6% 34.2%, 86.6% 65.8%, 65.2% 87.1%, 34.8% 87.1%, 13.4% 65.8%, 13.4% 34.2%)';

export const FsoCrestMark: React.FC<FsoCrestMarkProps> = ({
  size = 'md',
  variant = 'blended',
  className = '',
}) => {
  const [imgErr, setImgErr] = useState(false);

  if (variant === 'framed') {
    return (
      <div
        className={`relative overflow-hidden shrink-0 select-none bg-gradient-to-br from-[#0B3D91] via-[#1557B0] to-[#082B66] ring-1 ring-black/[0.08] dark:ring-white/[0.16] shadow-sm shadow-[#0B3D91]/20 flex items-center justify-center ${SIZE_CLASSES[size]} ${FRAMED_RADIUS[size]} ${className}`}
      >
        {!imgErr ? (
          <img
            src={FSO_CREST_LOGO}
            alt="Blason officiel de la Faculté des Sciences d'Oujda"
            referrerPolicy="no-referrer"
            onError={() => setImgErr(true)}
            className="w-full h-full object-cover scale-[1.04]"
          />
        ) : (
          <div className="flex flex-col items-center justify-center text-white">
            <GraduationCap className={size === 'xl' ? 'w-8 h-8 mb-0.5' : 'w-4 h-4'} />
            {size === 'xl' && (
              <span className="font-display font-extrabold text-sm tracking-wider">FSO</span>
            )}
          </div>
        )}
      </div>
    );
  }

  return (
    <div
      className={`relative shrink-0 select-none flex items-center justify-center drop-shadow-[0_6px_14px_rgba(11,61,145,0.16)] dark:drop-shadow-[0_6px_16px_rgba(0,0,0,0.45)] ${SIZE_CLASSES[size]} ${className}`}
    >
      {!imgErr ? (
        <img
          src={FSO_CREST_LOGO}
          alt="Blason officiel de la Faculté des Sciences d'Oujda"
          referrerPolicy="no-referrer"
          onError={() => setImgErr(true)}
          style={{ clipPath: OCTAGON_CLIP }}
          className="w-full h-full object-cover scale-[1.35]"
        />
      ) : (
        <div className="w-full h-full rounded-full bg-[#0B3D91] flex flex-col items-center justify-center text-white">
          <GraduationCap className={size === 'xl' ? 'w-8 h-8 mb-0.5' : 'w-4 h-4'} />
          {size === 'xl' && (
            <span className="font-display font-extrabold text-xs tracking-wider">FSO</span>
          )}
        </div>
      )}
    </div>
  );
};
