"use client";

import { useEffect, useRef, useState, useSyncExternalStore } from "react";
import { useMotion, useReducedMotion } from "../motion/motionStore";
import { CrossIcon, PlayIcon } from "./icons";

const KEY = "diffloom-video-peek";
const video = { full: "/video/diffloom.mp4", preview: "/video/diffloom-preview.mp4", poster: "/video/diffloom-poster.jpg" };

/** True once the page has scrolled past the hero, so the corner stays clear at first. */
function useScrolledPast(y: number) {
  return useSyncExternalStore(
    (on) => {
      window.addEventListener("scroll", on, { passive: true });
      return () => window.removeEventListener("scroll", on);
    },
    () => window.scrollY > y,
    () => false,
  );
}

/**
 * A small muted preview in the corner. Pressing it opens the full video, with sound,
 * in a dialog. Dismissing it hides it for the rest of the visit.
 */
export function VideoPeek() {
  const scrolled = useScrolledPast(480);
  const motion = useMotion();
  const reduced = useReducedMotion();
  const [dismissed, setDismissed] = useState(false);
  const [open, setOpen] = useState(false);
  const preview = useRef<HTMLVideoElement>(null);
  const full = useRef<HTMLVideoElement>(null);
  const dialog = useRef<HTMLDialogElement>(null);

  const stored = useSyncExternalStore(
    () => () => {},
    () => sessionStorage.getItem(KEY) === "1",
    () => true,
  );
  const hidden = stored || dismissed;
  const shown = scrolled && !hidden;
  const playing = shown && motion && !reduced && !open;

  useEffect(() => {
    const v = preview.current;
    if (!v) return;
    if (playing) v.play().catch(() => {});
    else v.pause();
  }, [playing]);

  function openVideo() {
    setOpen(true);
    dialog.current?.showModal();
    const v = full.current;
    if (v) {
      v.currentTime = 0;
      v.play().catch(() => {});
    }
  }

  function dismiss() {
    sessionStorage.setItem(KEY, "1");
    setDismissed(true);
  }

  return (
    <>
      {!hidden && (
        <div
          inert={!shown}
          className={`fixed right-5 bottom-5 z-40 hidden w-[264px] transition-[opacity,translate] duration-500 ease-out sm:block ${shown ? "translate-y-0 opacity-100" : "pointer-events-none translate-y-4 opacity-0"}`}
        >
          <p aria-hidden="true" className="mb-2 flex items-end justify-end gap-1 pr-6 font-serif text-[17px] text-ink italic">
            watch it with sound
            <svg width="26" height="22" viewBox="0 0 26 22" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" className="mb-[-6px]">
              <path d="M2 4c9-3 17 1 19 12M21 16l-4.5-2.5M21 16l2-4.6" />
            </svg>
          </p>
          <div className="relative rounded-[20px] border border-line bg-white p-3 shadow-float">
            <button
              type="button"
              onClick={openVideo}
              aria-label="Play the Diffloom video with sound"
              className="group block w-full cursor-pointer text-left"
            >
              <span className="mb-2.5 block text-center text-[14px] font-semibold tracking-[-0.01em]">
                Review it <span className="font-serif text-[16px] font-normal text-accent italic">once.</span>
              </span>
              <span className="relative block overflow-hidden rounded-[12px] border border-line">
                <video
                  ref={preview}
                  src={video.preview}
                  poster={video.poster}
                  muted
                  loop
                  playsInline
                  preload="metadata"
                  aria-hidden="true"
                  className="block aspect-video w-full object-cover"
                />
                <span className="absolute inset-0 grid place-items-center bg-ink/0 transition-colors group-hover:bg-ink/10">
                  <span className="grid size-10 place-items-center rounded-full bg-white/95 text-ink opacity-0 shadow-chip transition-opacity group-hover:opacity-100 group-focus-visible:opacity-100">
                    <PlayIcon size={16} />
                  </span>
                </span>
              </span>
            </button>
            <button
              type="button"
              onClick={dismiss}
              aria-label="Hide the video preview"
              className="absolute -top-3 -right-3 grid size-7 cursor-pointer place-items-center rounded-full border border-line bg-white text-ink shadow-chip hover:scale-105"
            >
              <CrossIcon size={14} />
            </button>
          </div>
        </div>
      )}

      <dialog
        ref={dialog}
        aria-label="Diffloom video"
        onClose={() => {
          setOpen(false);
          full.current?.pause();
        }}
        onClick={(e) => {
          if (e.target === e.currentTarget) dialog.current?.close();
        }}
        className="m-auto w-[min(1120px,92vw)] overflow-visible bg-transparent p-0 backdrop:bg-white/75 backdrop:backdrop-blur-md"
      >
        <div className="relative rounded-card border border-line bg-white p-3 shadow-float">
          <video ref={full} src={video.full} poster={video.poster} controls playsInline preload="none" className="block aspect-video w-full rounded-[14px] bg-ink" />
          <button
            type="button"
            onClick={() => dialog.current?.close()}
            aria-label="Close the video"
            className="absolute -top-5 -right-5 grid size-11 cursor-pointer place-items-center rounded-full border-2 border-ink bg-white text-ink shadow-chip hover:scale-105"
          >
            <CrossIcon size={18} />
          </button>
        </div>
      </dialog>
    </>
  );
}
