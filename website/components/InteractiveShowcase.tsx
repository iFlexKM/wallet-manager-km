"use client";

import { useState } from "react";
import {
  TrendingUp,
  PlusCircle,
  Target,
  FileText,
  Delete,
  CheckCircle2,
  HandCoins,
} from "lucide-react";

type ShowcaseTab = "cashflow" | "quickadd" | "goals" | "budgets";

const tabs: { id: ShowcaseTab; label: string; icon: typeof TrendingUp }[] = [
  { id: "cashflow", label: "Cash Flow", icon: TrendingUp },
  { id: "quickadd", label: "3-Col Keypad", icon: PlusCircle },
  { id: "goals", label: "Goals & Udhaar", icon: Target },
  { id: "budgets", label: "Budgets & PDF", icon: FileText },
];

export default function InteractiveShowcase() {
  const [activeTab, setActiveTab] = useState<ShowcaseTab>("cashflow");

  return (
    <section
      id="screenshots"
      className="relative py-20 lg:py-28 bg-[#F8F7F4] dark:bg-[#090D16] border-t border-[#E8E6E1] dark:border-[#1F2937] transition-colors duration-200"
    >
      <div className="relative max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-10">
          <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#10B981]/10 text-[#10B981] border border-[#10B981]/25 text-xs font-bold uppercase tracking-wider mb-4">
            Interactive App Preview
          </div>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111318] dark:text-[#F9FAFB] tracking-tight mb-4">
            Designed for calm daily focus
          </h2>
          <p className="text-[#6B7280] dark:text-[#9CA3AF] text-base">
            Switch tabs below—and toggle Light or Dark mode in the top bar—to
            preview every redesigned screen in v1.4.4.
          </p>
        </div>

        {/* Segmented Pill Tabs */}
        <div className="flex justify-center mb-10">
          <div className="inline-flex flex-wrap justify-center gap-1.5 p-1.5 rounded-full bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] shadow-editorial-sm">
            {tabs.map((tab) => {
              const Icon = tab.icon;
              const selected = activeTab === tab.id;
              return (
                <button
                  key={tab.id}
                  onClick={() => setActiveTab(tab.id)}
                  className={`flex items-center gap-2 px-4 py-2 rounded-full text-xs font-bold transition-all ${
                    selected
                      ? "bg-[#D99B26] text-white shadow-glow-amber"
                      : "text-[#6B7280] dark:text-[#9CA3AF] hover:text-[#111318] dark:hover:text-[#F9FAFB]"
                  }`}
                >
                  <Icon className="w-3.5 h-3.5" />
                  <span>{tab.label}</span>
                </button>
              );
            })}
          </div>
        </div>

        {/* Interactive Phone Screen */}
        <div className="flex justify-center">
          <div className="w-full max-w-md rounded-[32px] bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] p-6 shadow-editorial-md">
            {activeTab === "cashflow" && (
              <div className="space-y-4">
                <div className="grid grid-cols-3 gap-1 p-1 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-center text-xs font-bold">
                  <div className="py-1.5 text-[#6B7280] dark:text-[#9CA3AF]">Week</div>
                  <div className="py-1.5 rounded-xl bg-[#D99B26] text-white">Month</div>
                  <div className="py-1.5 text-[#6B7280] dark:text-[#9CA3AF]">Year</div>
                </div>

                <div className="p-5 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937]">
                  <div className="flex items-center justify-between mb-1">
                    <span className="text-xs text-[#6B7280] dark:text-[#9CA3AF] font-semibold">
                      Net Cash Flow
                    </span>
                    <span className="text-[11px] font-bold text-[#10B981] tabular-nums">
                      +12.4% vs last mo
                    </span>
                  </div>
                  <div className="text-2xl font-extrabold text-[#111318] dark:text-[#F9FAFB] tabular-nums mb-4">
                    +₹44,320
                  </div>
                  {/* Straight-segment SVG Cashflow (no overshoot) */}
                  <svg viewBox="0 0 300 84" className="w-full h-20 overflow-visible">
                    <defs>
                      <linearGradient id="cashflowFill" x1="0" y1="0" x2="0" y2="1">
                        <stop offset="0%" stopColor="#10B981" stopOpacity="0.25" />
                        <stop offset="100%" stopColor="#10B981" stopOpacity="0" />
                      </linearGradient>
                    </defs>
                    <polygon
                      points="0,68 60,54 120,60 180,34 240,40 300,18 300,84 0,84"
                      fill="url(#cashflowFill)"
                    />
                    <polyline
                      points="0,68 60,54 120,60 180,34 240,40 300,18"
                      fill="none"
                      stroke="#10B981"
                      strokeWidth="2.5"
                      strokeLinejoin="round"
                      strokeLinecap="round"
                    />
                  </svg>
                </div>

                <div className="grid grid-cols-2 gap-3 tabular-nums">
                  <div className="p-4 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937]">
                    <div className="text-xs text-[#6B7280] dark:text-[#9CA3AF]">In (Income)</div>
                    <div className="text-lg font-extrabold text-[#10B981] mt-1">+₹68,500</div>
                  </div>
                  <div className="p-4 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937]">
                    <div className="text-xs text-[#6B7280] dark:text-[#9CA3AF]">Out (Expense)</div>
                    <div className="text-lg font-extrabold text-[#EF4444] mt-1">-₹24,180</div>
                  </div>
                </div>
              </div>
            )}

            {activeTab === "quickadd" && (
              <div className="space-y-4">
                <div className="grid grid-cols-3 gap-1 p-1 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-center text-xs font-bold">
                  <div className="py-1.5 rounded-xl bg-[#EF4444]/15 text-[#EF4444]">Expense</div>
                  <div className="py-1.5 text-[#6B7280] dark:text-[#9CA3AF]">Income</div>
                  <div className="py-1.5 text-[#6B7280] dark:text-[#9CA3AF]">Transfer</div>
                </div>

                <div className="p-4 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-center">
                  <div className="text-3xl font-extrabold text-[#EF4444] tabular-nums mb-2">
                    ₹ 450
                  </div>
                  <div className="flex justify-center gap-1.5">
                    {["+₹20", "+₹50", "+₹100", "+₹500"].map((p) => (
                      <span
                        key={p}
                        className="px-2.5 py-1 rounded-full bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] text-[11px] font-semibold text-[#111318] dark:text-[#F9FAFB] tabular-nums"
                      >
                        {p}
                      </span>
                    ))}
                  </div>
                </div>

                {/* Minimal 3-Column Editorial Keypad */}
                <div className="rounded-2xl border border-[#E8E6E1] dark:border-[#1F2937] overflow-hidden grid grid-cols-3 divide-x divide-y divide-[#E8E6E1] dark:divide-[#1F2937] bg-white dark:bg-[#111827] text-[#111318] dark:text-[#F9FAFB] text-lg font-medium tabular-nums">
                  {["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0"].map((k) => (
                    <div key={k} className="h-11 flex items-center justify-center">
                      {k}
                    </div>
                  ))}
                  <div
                    className="h-11 flex items-center justify-center text-[#6B7280] dark:text-[#9CA3AF]"
                    title="Backspace (long-press to clear)"
                  >
                    <Delete className="w-5 h-5" />
                  </div>
                </div>

                <div className="py-3 rounded-full bg-[#D99B26] text-white font-extrabold text-xs text-center shadow-glow-amber">
                  Save Transaction
                </div>
              </div>
            )}

            {activeTab === "goals" && (
              <div className="space-y-3.5">
                <div className="p-4 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937]">
                  <div className="flex items-center justify-between mb-1.5">
                    <span className="text-xs font-bold text-[#111318] dark:text-[#F9FAFB]">
                      Emergency Fund
                    </span>
                    <span className="text-xs font-bold text-[#10B981] tabular-nums">75%</span>
                  </div>
                  <div className="h-2 rounded-full bg-[#E8E6E1] dark:bg-[#1F2937] overflow-hidden mb-2">
                    <div className="h-full w-3/4 bg-[#10B981] rounded-full" />
                  </div>
                  <div className="flex justify-between text-[11px] text-[#6B7280] dark:text-[#9CA3AF] tabular-nums">
                    <span>Saved: ₹75,000</span>
                    <span>Target: ₹1,00,000</span>
                  </div>
                </div>

                <div className="p-4 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] flex items-center justify-between">
                  <div className="flex items-center gap-3">
                    <div className="w-9 h-9 rounded-xl bg-[#D99B26]/15 text-[#D99B26] flex items-center justify-center">
                      <HandCoins className="w-4 h-4" />
                    </div>
                    <div>
                      <div className="text-xs font-bold text-[#111318] dark:text-[#F9FAFB]">
                        Udhaar • Rahul (To Receive)
                      </div>
                      <div className="text-[11px] text-[#6B7280] dark:text-[#9CA3AF]">
                        Pending • One-tap settle to ledger
                      </div>
                    </div>
                  </div>
                  <span className="text-xs font-extrabold text-[#10B981] tabular-nums">
                    +₹2,500
                  </span>
                </div>
              </div>
            )}

            {activeTab === "budgets" && (
              <div className="space-y-3.5">
                <div className="p-4 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937]">
                  <div className="flex items-center justify-between mb-1.5">
                    <span className="text-xs font-bold text-[#111318] dark:text-[#F9FAFB]">
                      Food &amp; Dining Budget
                    </span>
                    <span className="text-xs font-bold text-[#D99B26] tabular-nums">
                      ₹4,200 / ₹6,000
                    </span>
                  </div>
                  <div className="h-2 rounded-full bg-[#E8E6E1] dark:bg-[#1F2937] overflow-hidden">
                    <div className="h-full w-[70%] bg-[#D99B26] rounded-full" />
                  </div>
                </div>

                <div className="p-4 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] flex items-center justify-between">
                  <div className="flex items-center gap-3">
                    <div className="w-9 h-9 rounded-xl bg-[#10B981]/10 text-[#10B981] flex items-center justify-center">
                      <CheckCircle2 className="w-4 h-4" />
                    </div>
                    <div>
                      <div className="text-xs font-bold text-[#111318] dark:text-[#F9FAFB]">
                        Monthly PDF Summary
                      </div>
                      <div className="text-[11px] text-[#6B7280] dark:text-[#9CA3AF]">
                        Totals, category table &amp; full ledger
                      </div>
                    </div>
                  </div>
                  <span className="px-3 py-1 rounded-full bg-[#D99B26] text-white text-[11px] font-bold">
                    Export
                  </span>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>
    </section>
  );
}
