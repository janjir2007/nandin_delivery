"use client";

export function PageHeader({ title, subtitle, actions }: { title: string; subtitle?: React.ReactNode; actions?: React.ReactNode }) {
  return (
    <div className="hd">
      <div>
        <h1>{title}</h1>
        {subtitle && <p className="mute s">{subtitle}</p>}
      </div>
      {actions}
    </div>
  );
}
