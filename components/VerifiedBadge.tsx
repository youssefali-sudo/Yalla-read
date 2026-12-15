import { BadgeCheck } from "lucide-react";

type VerifiedBadgeProps = { label?: string; size?: "sm" | "md" };

export function VerifiedBadge({ label, size = "sm" }: VerifiedBadgeProps) {
  return (
    <span
      className={`yalla-verified yalla-verified--${size}`}
      role="img"
      aria-label={label || "حساب موثق"}
      title={label || "حساب موثق"}
    >
      <BadgeCheck aria-hidden="true" size={size === "md" ? 18 : 15} />
    </span>
  );
}
