"use client";

import { useState } from "react";
import {
  LayoutGrid,
  PlusCircle,
  Target,
  FileText,
  Delete,
  CheckCircle2,
  HandCoins,
} from "lucide-react";

type ShowcaseTab = "bento" | "quickadd" | "goals" | "budgets";

const tabs: { id: ShowcaseTab; label: string; icon: typeof LayoutGrid }[] = [
  { id: "bento", label: "Bento Home", icon: LayoutGrid },
  { id: "quickadd", label: "Full-Screen Form", icon: PlusCircle },
  { id: "goals", label: "Goals & Udhaar", icon: Target },
  { id: "budgets", label: "Budgets & PDF", icon: FileText },
];

export default function InteractiveShowcase() {
  const [activeTab, setActiveTab] = useState<ShowcaseTab>("bento");

  return (
    <section
      id="screenshots"
      className="relative py-20 lg:py-24 border-t-2 border-[#111111] dark:border-[#F5F2E8]"
    >
      <div className="relative max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-10">
          <div className="inline-flex items-center gap-1.5 px-3.5 py-1 neo-badge bg-[#B8E8D2] text-[#111111] text-xs font-extrabold uppercase tracking-wider mb-4">
            Interactive App Preview
          </div>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111111] dark:text-[#F5F2E8] tracking-tight mb-4">
            Tactile, crisp &amp; fast
          </h2>
          <p className="text-[#4B4B4B] dark:text-[#B8B4A8] text-base font-medium">
            Switch tabs below—and toggle Light or Dark mode in the top bar—to
            preview the Pastel-Bento redesign.
          </p>
        </div>

        {/* Tab Switcher */}
        <div className="flex justify-center mb-10">
          <div className="inline-flex flex-wrap justify-center gap-2 p-1.5 neo-card bg-white dark:bg-[#1F1F1F]">
            {tabs.map((tab) => {
              const Icon = tab.icon;
              const selected = activeTab === tab.id;
              return (
                <button
                  key={tab.id}
                  onClick={() => setActiveTab(tab.id)}
                  className={`flex items-center gap-2 px-4 py-2 rounded-xl text-xs font-extrabold transition-all ${
                    selected
                      ? "bg-[#FFE55C] text-[#111111] border-[1.5px] border-[#111111]"
                      : "text-[#4B4B4B] dark:text-[#B8B4A8] hover:text-[#111111] dark:hover:text-[#F5F2E8]"
                  }`}
                >
                  <Icon className="w-3.5 h-3.5" />
                  <span>{tab.label}</span>
                </button>
              );
            })}
          </div>
        </div>

        {/* Interactive Screen Card */}
        <div className="flex justify-center">
          <div className="w-full max-w-md neo-card bg-white dark:bg-[#1F1F1F] p-6">
            {activeTab === "bento" && (
              <div className="space-y-3.5 text-[#111111]">
                <div className="p-4 rounded-2xl bg-[#FFE55C] border-2 border-[#111111] shadow-[3px_3px_0px_#111111]">
                  <div className="text-[11px] font-extrabold uppercase tracking-wider">
                    Total Balance
                  </div>
                  <div className="text-3xl font-extrabold tabular-nums mt-1">
                    ₹1,42,850
                  </div>
                </div>
                <div className="grid grid-cols-2 gap-3">
                  <div className="p-3.5 rounded-2xl bg-[#B8E8D2] border-2 border-[#111111] shadow-[2px_2px_0px_#111111]">
                    <div className="text-[10px] font-extrabold uppercase">Income</div>
                    <div className="text-lg font-extrabold tabular-nums mt-1">+₹68,500</div>
                  </div>
                  <div className="p-3.5 rounded-2xl bg-[#FFB7B2] border-2 border-[#111111] shadow-[2px_2px_0px_#111111]">
                    <div className="text-[10px] font-extrabold uppercase">Expenses</div>
                    <div className="text-lg font-extrabold tabular-nums mt-1">-₹24,180</div>
                  </div>
                  <div className="p-3.5 rounded-2xl bg-[#D6C7FF] border-2 border-[#111111] shadow-[2px_2px_0px_#111111]">
                    <div className="text-[10px] font-extrabold uppercase">Udhaar</div>
                    <div className="text-lg font-extrabold tabular-nums mt-1">+₹2,500</div>
                  </div>
                  <div className="p-3.5 rounded-2xl bg-[#FFEBB2] border-2 border-[#111111] shadow-[2px_2px_0px_#111111]">
                    <div className="text-[10px] font-extrabold uppercase">Goals</div>
                    <div className="text-lg font-extrabold tabular-nums mt-1">₹75,000</div>
                  </div>
                </div>
              </div>
            )}

            {activeTab === "quickadd" && (
              <div className="space-y-3.5">
                <div className="grid grid-cols-3 gap-2 text-center text-xs font-extrabold">
                  <div className="py-2 rounded-xl bg-[#B8E8D2] text-[#111111] border-[1.5px] border-[#111111]">
                    Income
                  </div>
                  <div className="py-2 rounded-xl bg-[#FFB7B2] text-[#111111] border-2 border-[#111111] shadow-[2px_2px_0px_#111111]">
                    Expense
                  </div>
                  <div className="py-2 rounded-xl bg-[#FFFDF4] dark:bg-[#141414] border-[1.5px] border-[#111111] dark:border-[#F5F2E8]">
                    Transfer
                  </div>
                </div>

                <div className="neo-row bg-[#FFFDF4] dark:bg-[#141414] divide-y divide-[#111111] dark:divide-[#F5F2E8] text-xs font-bold">
                  <div className="px-3.5 py-2.5 flex justify-between">
                    <span className="text-[#4B4B4B] dark:text-[#B8B4A8]">Amount</span>
                    <span className="font-extrabold tabular-nums">₹ 450</span>
                  </div>
                  <div className="px-3.5 py-2.5 flex justify-between">
                    <span className="text-[#4B4B4B] dark:text-[#B8B4A8]">Category</span>
                    <span>Food &amp; Dining / Lunch</span>
                  </div>
                  <div className="px-3.5 py-2.5 flex justify-between">
                    <span className="text-[#4B4B4B] dark:text-[#B8B4A8]">Account</span>
                    <span>Cash</span>
                  </div>
                </div>

                {/* Minimal 3-Column Keypad */}
                <div className="rounded-2xl border-2 border-[#111111] dark:border-[#F5F2E8] overflow-hidden grid grid-cols-3 divide-x divide-y divide-[#111111] dark:divide-[#F5F2E8] bg-[#FFFDF4] dark:bg-[#141414] text-lg font-bold tabular-nums">
                  {["1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "0"].map((k) => (
                    <div key={k} className="h-11 flex items-center justify-center">
                      {k}
                    </div>
                  ))}
                  <div className="h-11 flex items-center justify-center">
                    <Delete className="w-5 h-5" />
                  </div>
                </div>

                <div className="neo-btn py-3 bg-[#FFE55C] text-[#111111] font-extrabold text-xs text-center">
                  Save Transaction
                </div>
              </div>
            )}

            {activeTab === "goals" && (
              <div className="space-y-3.5 text-[#111111]">
                <div className="p-4 rounded-2xl bg-[#FFEBB2] border-2 border-[#111111] shadow-[3px_3px_0px_#111111]">
                  <div className="flex items-center justify-between mb-1.5">
                    <span className="text-xs font-extrabold">Emergency Fund</span>
                    <span className="text-xs font-extrabold tabular-nums">75%</span>
                  </div>
                  <div className="h-3 rounded-full bg-white border-[1.5px] border-[#111111] overflow-hidden mb-2">
                    <div className="h-full w-3/4 bg-[#B8E8D2]" />
                  </div>
                  <div className="flex justify-between text-[11px] font-bold tabular-nums">
                    <span>Saved: ₹75,000</span>
                    <span>Target: ₹1,00,000</span>
                  </div>
                </div>

                <div className="p-4 rounded-2xl bg-[#D6C7FF] border-2 border-[#111111] shadow-[3px_3px_0px_#111111] flex items-center justify-between">
                  <div className="flex items-center gap-3">
                    <div className="w-9 h-9 rounded-xl bg-white border-[1.5px] border-[#111111] flex items-center justify-center">
                      <HandCoins className="w-4 h-4" />
                    </div>
                    <div>
                      <div className="text-xs font-extrabold">Udhaar • Rahul</div>
                      <div className="text-[11px] font-semibold opacity-80">
                        To Receive • One-tap settle
                      </div>
                    </div>
                  </div>
                  <span className="text-xs font-extrabold tabular-nums">+₹2,500</span>
                </div>
              </div>
            )}

            {activeTab === "budgets" && (
              <div className="space-y-3.5 text-[#111111]">
                <div className="p-4 rounded-2xl bg-[#FFB7B2] border-2 border-[#111111] shadow-[3px_3px_0px_#111111]">
                  <div className="flex items-center justify-between mb-1.5">
                    <span className="text-xs font-extrabold">Food &amp; Dining</span>
                    <span className="text-xs font-extrabold tabular-nums">₹4,200 / ₹6,000</span>
                  </div>
                  <div className="h-3 rounded-full bg-white border-[1.5px] border-[#111111] overflow-hidden">
                    <div className="h-full w-[70%] bg-[#FFE55C]" />
                  </div>
                </div>

                <div className="p-4 rounded-2xl bg-[#B8E8D2] border-2 border-[#111111] shadow-[3px_3px_0px_#111111] flex items-center justify-between">
                  <div className="flex items-center gap-3">
                    <div className="w-9 h-9 rounded-xl bg-white border-[1.5px] border-[#111111] flex items-center justify-center">
                      <CheckCircle2 className="w-4 h-4" />
                    </div>
                    <div>
                      <div className="text-xs font-extrabold">Monthly PDF Summary</div>
                      <div className="text-[11px] font-semibold opacity-80">
                        Totals, category table &amp; ledger
                      </div>
                    </div>
                  </div>
                  <span className="px-3 py-1 rounded-xl bg-[#FFE55C] border-[1.5px] border-[#111111] text-[11px] font-extrabold">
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
