import {
  TrendingUp,
  SunMoon,
  CalendarClock,
  Target,
  FileText,
  Calculator,
} from "lucide-react";

const features = [
  {
    icon: TrendingUp,
    title: "Net Cash Flow Dashboard",
    description:
      "Track direction over balance with Week, Month, and Year switchers, side-by-side In/Out cards, and category spending breakdown.",
    accent: "text-[#D99B26] bg-[#D99B26]/10 border-[#D99B26]/25",
  },
  {
    icon: SunMoon,
    title: "Light, Dark & System Themes",
    description:
      "Warm editorial off-white (#F8F7F4) in daylight and deep slate (#090D16) at night, adapting automatically to your system preference.",
    accent: "text-[#10B981] bg-[#10B981]/10 border-[#10B981]/25",
  },
  {
    icon: CalendarClock,
    title: "Recurring & 8:00 PM Reminders",
    description:
      "Schedule weekly, monthly, or yearly EMIs and bills with auto-log or reminder-only mode, plus a clean 8:00 PM daily reminder.",
    accent: "text-[#D99B26] bg-[#D99B26]/10 border-[#D99B26]/25",
  },
  {
    icon: Target,
    title: "Savings Goals & Udhaar",
    description:
      "Visual progress bars for your savings targets alongside a dedicated To Receive (Lent) & To Pay (Borrowed) tracker with one-tap settlement.",
    accent: "text-[#10B981] bg-[#10B981]/10 border-[#10B981]/25",
  },
  {
    icon: FileText,
    title: "Receipts & Monthly PDF Export",
    description:
      "Attach offline bill photos stored privately on-device, and generate clean Monthly PDF financial summaries or CSV backups in one tap.",
    accent: "text-[#EF4444] bg-[#EF4444]/10 border-[#EF4444]/25",
  },
  {
    icon: Calculator,
    title: "Minimal 3-Column Quick-Add",
    description:
      "Log Expense, Income, or Transfer in seconds using the flat 3-column editorial keypad (long-press backspace to clear) and preset chips.",
    accent: "text-[#D99B26] bg-[#D99B26]/10 border-[#D99B26]/25",
  },
];

export default function FeatureGrid() {
  return (
    <section
      id="features"
      className="relative py-20 lg:py-28 bg-[#F8F7F4] dark:bg-[#090D16] border-t border-[#E8E6E1] dark:border-[#1F2937] transition-colors duration-200"
    >
      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-14">
          <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#D99B26]/10 text-[#D99B26] border border-[#D99B26]/25 text-xs font-bold uppercase tracking-wider mb-4">
            What&apos;s New in v1.4.3
          </div>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111318] dark:text-[#F9FAFB] tracking-tight mb-4">
            Everything you need, zero clutter
          </h2>
          <p className="text-[#6B7280] dark:text-[#9CA3AF] text-base">
            Built with a calm editorial interface on top of an offline-first
            SQLite ledger and optional Google Drive AppData sync.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {features.map((item) => {
            const Icon = item.icon;
            return (
              <div
                key={item.title}
                className="p-6 rounded-3xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] hover:border-[#D99B26]/50 transition-all duration-200 shadow-editorial-sm"
              >
                <div
                  className={`w-12 h-12 rounded-2xl border flex items-center justify-center mb-5 ${item.accent}`}
                >
                  <Icon className="w-6 h-6" />
                </div>
                <h3 className="text-lg font-bold text-[#111318] dark:text-[#F9FAFB] mb-2">
                  {item.title}
                </h3>
                <p className="text-sm text-[#6B7280] dark:text-[#9CA3AF] leading-relaxed">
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
