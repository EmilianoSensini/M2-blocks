import { 
  useEffect, 
  useRef 
} from "react";

interface BackgroundMusicProps {
  isMuted: boolean;
  volume: number;
}

export default function BackgroundMusic({ isMuted, volume }: BackgroundMusicProps) {
  const audioRef = useRef<HTMLAudioElement | null>(null);

  useEffect(() => {
    if (!audioRef.current) {
      const audio = new Audio("/backgroundMusic.mp3");
      audio.loop = true;
      audio.volume = volume;
      audioRef.current = audio;
    }

    if (!isMuted) {
      audioRef.current.volume = volume;
      audioRef.current.play().catch(() => {});
    } else {
      audioRef.current.pause();
    }

    return () => {
      audioRef.current?.pause();
    };
  }, [isMuted, volume]);

  return null;
}
