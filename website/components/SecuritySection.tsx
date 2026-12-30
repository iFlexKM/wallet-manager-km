import {
  ShieldCheck,
  Fingerprint,
  EyeOff,
  Trash2,
} from "lucide-react";

const securityPillars = [
  {
    icon: Fingerprint,
    title: "PIN + Biometric Auto-Lock",
    description:
      "Your 4-digit passcode is salted and SHA-256 hashed in Android Keystore, with automatic re-lock whenever the app resumes from background.",
    accent: "bg-[#D99B26]/10 text-[#D99B26] border-[#D99B26]/25",
  },
  {
    icon: EyeOff,
    title: "Zero SMS or Telemetry",
    description:
      "We never request SMS or Contact permissions, and include zero ad networks or analytics SDKs. Open-source MIT code you can audit anytime.",
    accent: "bg-[#10B981]/10 text-[#10B981] border-[#10B981]/25",
  },
  {
    icon: Trash2,
    title: "Delete Account Permanently",
    description:
      "Full data ownership in Settings: permanently wipe your Firebase Auth account, local SQLite database, receipt photos, and preferences in one flow.",
    accent: "bg-[#EF4444]/10 text-[#EF4444] border-[#EF4444]/25",
  },
];

export default function SecuritySection() {
  return (
    <section
      id="security"
      className="relative py-20 lg:py-28 bg-[#F8F7F4] dark:bg-[#090D16] border-t border-[#E8E6E1] dark:border-[#1F2937] transition-colors duration-200"
    >
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-14">
          <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#10B981]/10 text-[#10B981] border border-[#10B981]/25 text-xs font-bold uppercase tracking-wider mb-4">
            <ShieldCheck className="w-3.5 h-3.5" />
            Privacy &amp; Compliance
          </div>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111318] dark:text-[#F9FAFB] tracking-tight mb-4">
            Your financial ledger stays yours
          </h2>
          <p className="text-[#6B7280] dark:text-[#9CA3AF] text-base">
            Offline-first storage with optional Firebase sign-in and full
            in-app account &amp; data deletion whenever you choose.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-6">
          {securityPillars.map((pillar) => {
            const Icon = pillar.icon;
            return (
              <div
                key={pillar.title}
                className="p-7 rounded-3xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] flex flex-col shadow-editorial-sm"
              >
                <div
                  className={`w-12 h-12 rounded-2xl border flex items-center justify-center mb-5 ${pillar.accent}`}
                >
                  <Icon className="w-6 h-6" />
                </div>
                <h3 className="text-lg font-bold text-[#111318] dark:text-[#F9FAFB] mb-2">
                  {pillar.title}
                </h3>
                <p className="text-sm text-[#6B7280] dark:text-[#9CA3AF] leading-relaxed">
                  {pillar.description}
                </p>
              </div>
            );
          })}
        </div>
      </div>
    </section>
  );
}
