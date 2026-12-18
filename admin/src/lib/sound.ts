// Шинэ захиалгын дуу: WebAudio-оор хоёр богино "дин-дон" (файл хэрэггүй).
// Браузер хэрэглэгч хуудастай харьцахаас өмнө дуу тоглуулахыг хориглож болно.
let ctx: AudioContext | null = null;

export function beep() {
  try {
    ctx ??= new AudioContext();
    if (ctx.state === "suspended") void ctx.resume();
    const now = ctx.currentTime;
    [880, 660].forEach((freq, i) => {
      const osc = ctx!.createOscillator();
      const gain = ctx!.createGain();
      osc.frequency.value = freq;
      osc.type = "sine";
      const t = now + i * 0.22;
      gain.gain.setValueAtTime(0.0001, t);
      gain.gain.exponentialRampToValueAtTime(0.3, t + 0.02);
      gain.gain.exponentialRampToValueAtTime(0.0001, t + 0.2);
      osc.connect(gain).connect(ctx!.destination);
      osc.start(t);
      osc.stop(t + 0.22);
    });
  } catch {
    // Дуу дэмжихгүй браузер: тэмдэглэгээ хангалттай
  }
}
