"use client";

import Image from "next/image";
import { useEffect, useRef } from "react";
import type { PanelState } from "../ui/Tabs";

type Props = PanelState & { id: string; label: string };

/**
 * A screen recording of the Mac app. It plays from the start each time its tab is shown,
 * then holds its last frame. With motion off or reduced, or off screen, it is a still of
 * the finished picture.
 */
export function TourClip({ id, label, active, moving }: Props) {
  const video = useRef<HTMLVideoElement>(null);

  useEffect(() => {
    const clip = video.current;
    if (!clip) return;
    if (active) {
      clip.currentTime = 0;
      clip.play().catch(() => {});
    } else {
      clip.pause();
    }
  }, [active, moving]);

  const frame = "block h-auto w-full";
  return (
    <div className="overflow-hidden rounded-[14px] border border-line bg-white shadow-soft sm:rounded-[18px]">
      {moving ? (
        <video
          ref={video}
          className={frame}
          width={2240}
          height={1426}
          muted
          playsInline
          preload="auto"
          poster={`/tour/${id}.webp`}
          aria-label={label}
        >
          <source src={`/tour/${id}.webm`} type="video/webm" />
          <source src={`/tour/${id}.mp4`} type="video/mp4" />
        </video>
      ) : (
        <Image
          src={`/tour/${id}.webp`}
          alt={label}
          width={2240}
          height={1426}
          quality={90}
          sizes="(min-width: 1220px) 1120px, 96vw"
          className={frame}
        />
      )}
    </div>
  );
}
