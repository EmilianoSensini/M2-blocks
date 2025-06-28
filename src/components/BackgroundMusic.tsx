import { 
  useEffect, 
  useRef 
} from "react";

interface BackgroundMusicProps {
  isMuted: boolean;
}

export default function BackgroundMusic({ isMuted }: BackgroundMusicProps) {
  const audioRef = useRef<HTMLAudioElement | null>(null);

  useEffect(() => {
    if (!audioRef.current) {
      audioRef.current = new Audio("/music/background.mp3");
      audioRef.current.loop = true;
      audioRef.current.volume = 0.4;
    }
    if (!isMuted) {
      audioRef.current.play().catch(() => {
        console.log("Playback blocked, user interaction needed");
      });
    } else {
      audioRef.current.pause();
    }

    return () => {
      audioRef.current?.pause();
      audioRef.current = null;
    };
  }, [isMuted]);

  return null;
}