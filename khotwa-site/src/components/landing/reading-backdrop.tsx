"use client";

import { FiPause, FiPlay } from "react-icons/fi";
import { useEffect, useRef, useState } from "react";
import styles from "./marketing-home.module.css";

type Network = EventTarget & { saveData?: boolean };

export function ReadingBackdrop() {
  const player = useRef<HTMLVideoElement>(null);
  const [paused, setPaused] = useState(true);
  const [enabled, setEnabled] = useState(false);
  const [hasFrame, setHasFrame] = useState(false);

  useEffect(() => {
    const motion = matchMedia("(prefers-reduced-motion: reduce)");
    const data = matchMedia("(prefers-reduced-data: reduce)");
    const network = (navigator as Navigator & { connection?: Network }).connection;
    const restricted = () => motion.matches || data.matches || network?.saveData;
    if (restricted()) return;
    setEnabled(true);

    function sync() {
      if (restricted()) setEnabled(false);
    }
    const signals = [motion, data, network];
    signals.forEach(signal => signal?.addEventListener("change", sync));
    return () => signals.forEach(signal => signal?.removeEventListener("change", sync));
  }, []);

  return (
    <><div className={styles.backdrop} aria-hidden="true">
      <img src="/media/reading-poster.webp" width="960" height="540"
        srcSet="/media/reading-480.webp 480w, /media/reading-720.webp 720w, /media/reading-poster.webp 960w"
        sizes="100vw" fetchPriority="high" loading="eager" alt="" />
      {enabled && (
        <video ref={player} onPause={()=>setPaused(true)} onPlay={()=>setPaused(false)} src="/media/reading-intro.mp4" autoPlay muted loop playsInline disablePictureInPicture
          onPlaying={() => setHasFrame(true)} onError={() => setEnabled(false)}
          className={hasFrame ? styles.visibleFrame : undefined} />
      )}
    </div>
    {enabled && <button type="button" className={styles.videoControl}
      aria-label={paused ? "تشغيل الفيديو" : "إيقاف الفيديو مؤقتًا"}
      onClick={() => {
        const video=player.current;
        if (!video) return;
        if (video.paused) void video.play().catch(()=>setPaused(true));
        else video.pause();
      }}>{paused ? <FiPlay aria-hidden/> : <FiPause aria-hidden/>}</button>}
    </>
  );
}
