"use client";

import { Beef, Drumstick, Gift, Pizza, Snowflake } from "lucide-react";
import { imageSrc, tintOf } from "@/lib/format";
import type { CategoryKey } from "@/lib/types";

// Upload хийсэн зураг, эсвэл ангиллын өнгөтэй дэвсгэр дээр тэмдэг.
// demo-ийн SVG зургууд (pzm, loin …) апп-д asset болж орно; админд зөвхөн ялгах тэмдэг хангалттай.
export function ProductPic({ image, category, name, big }: { image: string; category: CategoryKey; name: string; big?: boolean }) {
  const src = imageSrc(image);
  const size = big ? 64 : 26;
  const Icon = category === "hot" ? (/пицца/i.test(name) ? Pizza : Drumstick) : category === "frozen" ? Snowflake : category === "ts" ? Gift : Beef;
  return (
    <div className={`pic${big ? " big" : ""}`} style={{ background: tintOf(category) }}>
      {/* eslint-disable-next-line @next/next/no-img-element -- backend-ээс шууд, хэмжээ нь тодорхойгүй */}
      {src ? <img src={src} alt="" /> : <Icon size={size} strokeWidth={1.6} aria-hidden />}
    </div>
  );
}
