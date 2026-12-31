import {
  ShieldCheck,
  Fingerprint,
  EyeOff,
  Trash2,
} from "lucide-react";

const securityPillars = [
  {
    icon: Fingerprint,
    title: "PIN, lockout & biometric lock",
    description:
      "4-digit passcode stored as a salted SHA-256 hash in Android Keystore, persistent escalating lockout after 5 wrong tries, and FLAG_SECURE screen hiding in Recents.",
    bg: "bg-[#FFEBB2] dark:bg-[#5C4B21] text-[#111111] dark:text-[#F5F2E8]",
  },
  {
    icon: EyeOff,
    title: "No SMS reading or ads",
    description:
      "No SMS, Contacts, or Location permissions, and no ad networks or in-app analytics SDKs. Optional Firebase Auth is used only if you sign in.",
    bg: "bg-[#B8E8D2] dark:bg-[#285944] text-[#111111] dark:text-[#F5F2E8]",
  },
  {
    icon: Trash2,
    title: "Delete account permanently",
    description:
      "In More → Delete account permanently, delete your Firebase Auth account, optional Google Drive backup, scheduled reminders, local database, and receipts.",
    bg: "bg-[#FFB7B2] dark:bg-[#6B2D2A] text-[#111111] dark:text-[#F5F2E8]",
  },
];

export default function SecuritySection() {
  return (
    <section
      id="security"
      className="relative py-20 lg:py-24 border-t-2 border-[#111111] dark:border-[#F5F2E8]"
    >
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-14">
          <div className="inline-flex items-center gap-1.5 px-3.5 py-1 neo-badge bg-[#B8E8D2] text-[#111111] text-xs font-extrabold uppercase tracking-wider mb-4">
            <ShieldCheck className="w-3.5 h-3.5" />
            Privacy &amp; Compliance
          </div>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111111] dark:text-[#F5F2E8] tracking-tight mb-4">
            Your financial ledger stays yours
          </h2>
          <p className="text-[#4B4B4B] dark:text-[#B8B4A8] text-base font-medium">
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
                className={`neo-card p-7 flex flex-col ${pillar.bg}`}
              >
                <div className="w-12 h-12 rounded-xl bg-white dark:bg-[#141414] border-2 border-[#111111] dark:border-[#F5F2E8] text-[#111111] dark:text-[#F5F2E8] flex items-center justify-center mb-5">
                  <Icon className="w-6 h-6" />
                </div>
                <h3 className="text-lg font-extrabold mb-2">{pillar.title}</h3>
                <p className="text-sm opacity-85 leading-relaxed font-medium">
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
