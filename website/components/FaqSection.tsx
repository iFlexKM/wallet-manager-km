"use client";

import { useState } from "react";
import { ChevronDown, HelpCircle } from "lucide-react";

const faqs = [
  {
    q: "Is Wallet Manager completely free and open source?",
    a: "Yes. Wallet Manager is 100% free, MIT-licensed open-source software with zero ads, zero subscriptions, and zero in-app purchases.",
  },
  {
    q: "Is my data stored offline or in the cloud?",
    a: "All transactions, accounts, budgets, goals, udhaar entries, and receipt photos are stored locally in an on-device SQLite database. You can optionally back up to your personal Google Drive AppData vault.",
  },
  {
    q: "How do Recurring Transactions and Daily Reminders work?",
    a: "You can schedule weekly, monthly, or yearly recurring bills and EMIs in auto-log or reminder-only mode, and enable a daily 8:00 PM reminder notification in Settings.",
  },
  {
    q: "How do Offline Receipts and Monthly PDF Exports work?",
    a: "Receipt photos are compressed and saved privately in your app's local documents folder. You can export any month's Income, Expense, Net Cash Flow, category breakdown, and transaction list as a clean PDF report.",
  },
  {
    q: "Can I permanently delete my account and data?",
    a: "Yes. Under More / Settings → Delete Account Permanently, you can wipe your Firebase Auth account, local SQLite database, receipt images, and preferences—even in offline-only mode.",
  },
];

export default function FaqSection() {
  const [openIndex, setOpenIndex] = useState<number | null>(0);

  return (
    <section
      id="faq"
      className="relative py-20 lg:py-28 bg-[#F8F7F4] dark:bg-[#090D16] border-t border-[#E8E6E1] dark:border-[#1F2937] transition-colors duration-200"
    >
      <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-12">
          <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-[#D99B26]/10 text-[#D99B26] border border-[#D99B26]/25 text-xs font-bold uppercase tracking-wider mb-4">
            <HelpCircle className="w-3.5 h-3.5" />
            FAQ
          </div>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111318] dark:text-[#F9FAFB] tracking-tight">
            Frequently asked questions
          </h2>
        </div>

        <div className="space-y-3">
          {faqs.map((item, idx) => {
            const isOpen = openIndex === idx;
            return (
              <div
                key={item.q}
                className="rounded-2xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] overflow-hidden shadow-editorial-sm"
              >
                <button
                  onClick={() => setOpenIndex(isOpen ? null : idx)}
                  className="w-full px-6 py-4 flex items-center justify-between text-left gap-4"
                >
                  <span className="text-sm sm:text-base font-bold text-[#111318] dark:text-[#F9FAFB]">
                    {item.q}
                  </span>
                  <ChevronDown
                    className={`w-5 h-5 text-[#D99B26] flex-shrink-0 transition-transform ${
                      isOpen ? "rotate-180" : ""
                    }`}
                  />
                </button>
                {isOpen && (
                  <div className="px-6 pb-5 text-sm text-[#6B7280] dark:text-[#9CA3AF] leading-relaxed border-t border-[#E8E6E1] dark:border-[#1F2937] pt-3">
                    {item.a}
                  </div>
                )}
              </div>
            );
          })}
        </div>
      </div>
    </section>
  );
}
