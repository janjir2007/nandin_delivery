import { Suspense } from "react";
import { FullScreen, Shell } from "@/components/shell";
import { Loading } from "@/components/states";

// Shell зөвхөн браузерт (token localStorage-д)
export default function AdminLayout({ children }: { children: React.ReactNode }) {
  return (
    <Suspense
      fallback={
        <FullScreen>
          <Loading />
        </FullScreen>
      }
    >
      <Shell>
        <Suspense fallback={<Loading />}>{children}</Suspense>
      </Shell>
    </Suspense>
  );
}
