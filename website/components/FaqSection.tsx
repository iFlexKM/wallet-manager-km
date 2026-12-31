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
    q: "How do recurring transactions and daily reminders work?",
    a: "Schedule weekly, monthly, or yearly recurring bills and EMIs in auto-log or reminder-only mode. Monthly and yearly schedules keep their original start day (e.g. Jan 31 → Feb 28 → Mar 31), and auto-log runs safely on app start and resume without duplicates.",
  },
  {
    q: "How do backups and receipts work?",
    a: "Receipt photos are stored privately inside the app folder and included in new .wmbak backup archives (both local and Google Drive AppData). Older .sqlite backups continue to restore, and invalid or newer-version backups are safely rejected.",
  },
  {
    q: "Can I permanently delete my account and data?",
    a: "Yes. Open More → Delete account permanently, confirm whether to also delete your Google Drive backup, and type DELETE. Scheduled reminders, local data, receipts, and your Firebase Auth account (if signed in) are wiped, and the app tells you if Drive deletion fails.",
  },
];

export default function FaqSection() {
  const [openIndex, setOpenIndex] = useState<number | null>(0);

  return (
    <section
      id="faq"
      className="relative py-20 lg:py-24 border-t-2 border-[#111111] dark:border-[#F5F2E8]"
    >
      <div className="max-w-3xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center mb-12">
          <div className="inline-flex items-center gap-1.5 px-3.5 py-1 neo-badge bg-[#FFEBB2] text-[#111111] text-xs font-extrabold uppercase tracking-wider mb-4">
            <HelpCircle className="w-3.5 h-3.5" />
            FAQ
          </div>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111111] dark:text-[#F5F2E8] tracking-tight">
            Frequently asked questions
          </h2>
        </div>

        <div className="space-y-3.5">
          {faqs.map((item, idx) => {
            const isOpen = openIndex === idx;
            return (
              <div
                key={item.q}
                className="neo-card bg-white dark:bg-[#1F1F1F] overflow-hidden"
              >
                <button
                  onClick={() => setOpenIndex(isOpen ? null : idx)}
                  className="w-full px-6 py-4 flex items-center justify-between text-left gap-4"
                >
                  <span className="text-sm sm:text-base font-extrabold text-[#111111] dark:text-[#F5F2E8]">
                    {item.q}
                  </span>
                  <ChevronDown
                    className={`w-5 h-5 text-[#111111] dark:text-[#F5F2E8] flex-shrink-0 transition-transform ${
                      isOpen ? "rotate-180" : ""
                    }`}
                  />
                </button>
                {isOpen && (
                  <div className="px-6 pb-5 text-sm font-medium text-[#4B4B4B] dark:text-[#B8B4A8] leading-relaxed border-t-[1.5px] border-[#111111] dark:border-[#F5F2E8] pt-3">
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
