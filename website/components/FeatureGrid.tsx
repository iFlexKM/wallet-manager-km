import {
  LayoutGrid,
  SunMoon,
  CalendarClock,
  Target,
  FileText,
  Calculator,
} from "lucide-react";

const features = [
  {
    icon: LayoutGrid,
    title: "2×2 Pastel Bento Dashboard",
    description:
      "See Total Balance in mustard yellow alongside Income, Expenses (% of budget), Udhaar, and Savings Goals in one crisp glance.",
    cardBg: "bg-[#FFE55C] dark:bg-[#D8BE3D] text-[#111111]",
  },
  {
    icon: SunMoon,
    title: "Light, Dark & System Themes",
    description:
      "Warm paper cream (#FFFDF4) with crisp #111111 ink borders in daylight, or sharp #141414 high-contrast cards at night.",
    cardBg: "bg-[#B8E8D2] dark:bg-[#285944] text-[#111111] dark:text-[#F5F2E8]",
  },
  {
    icon: CalendarClock,
    title: "Recurring & 8:00 PM Reminders",
    description:
      "Schedule weekly, monthly, or yearly EMIs and bills with auto-log or reminder-only mode, plus an 8:00 PM daily reminder.",
    cardBg: "bg-[#FFEBB2] dark:bg-[#5C4B21] text-[#111111] dark:text-[#F5F2E8]",
  },
  {
    icon: Target,
    title: "Savings Goals & Udhaar",
    description:
      "Hard-bordered progress bars for savings targets alongside a dedicated To Receive (Lent) & To Pay (Borrowed) tracker.",
    cardBg: "bg-[#D6C7FF] dark:bg-[#3E3166] text-[#111111] dark:text-[#F5F2E8]",
  },
  {
    icon: FileText,
    title: "Receipts & Monthly PDF Export",
    description:
      "Attach offline bill photos stored privately on-device, and generate clean Monthly PDF financial summaries or CSV backups.",
    cardBg: "bg-[#FFB7B2] dark:bg-[#6B2D2A] text-[#111111] dark:text-[#F5F2E8]",
  },
  {
    icon: Calculator,
    title: "Full-Screen Form & 3-Col Keypad",
    description:
      "Log entries with docked Amount keypad, 2-column Category/Subcategory split picker, Account selector, and Save / Continue.",
    cardBg: "bg-white dark:bg-[#1F1F1F] text-[#111111] dark:text-[#F5F2E8]",
  },
];

export default function FeatureGrid() {
  return (
    <section
      id="features"
      className="relative py-20 lg:py-24 border-t-2 border-[#111111] dark:border-[#F5F2E8]"
    >
      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-14">
          <div className="inline-flex items-center gap-1.5 px-3.5 py-1 neo-badge bg-[#FFE55C] text-[#111111] text-xs font-extrabold uppercase tracking-wider mb-4">
            Pastel-Bento Feature Set
          </div>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111111] dark:text-[#F5F2E8] tracking-tight mb-4">
            Everything you need, zero clutter
          </h2>
          <p className="text-[#4B4B4B] dark:text-[#B8B4A8] text-base font-medium">
            Built with a tactile Neo-Brutalist zine interface on top of an
            offline-first SQLite ledger and optional Google Drive AppData sync.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {features.map((item) => {
            const Icon = item.icon;
            return (
              <div
                key={item.title}
                className={`neo-card p-6 ${item.cardBg}`}
              >
                <div className="w-11 h-11 rounded-xl bg-white dark:bg-[#141414] border-2 border-[#111111] dark:border-[#F5F2E8] flex items-center justify-center mb-4 text-[#111111] dark:text-[#F5F2E8]">
                  <Icon className="w-5 h-5" />
                </div>
                <h3 className="text-lg font-extrabold mb-2">{item.title}</h3>
                <p className="text-sm opacity-85 leading-relaxed font-medium">
                  {item.description}
                </p>
              </div>
            );
          })}
        </div>
      </div>
    </section>
  );
}
