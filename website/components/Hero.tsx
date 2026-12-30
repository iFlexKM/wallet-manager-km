"use client";

import {
  Download,
  ShieldCheck,
  Cloud,
  FileText,
  CheckCircle2,
  Plus,
  Home,
  ReceiptText,
  PieChart,
  LayoutGrid,
  Bell,
  Eye,
  Utensils,
  Briefcase,
  ArrowDownLeft,
  ArrowUpRight,
  Handshake,
  PiggyBank,
} from "lucide-react";
import { GithubIcon } from "@/components/icons/GithubIcon";
import { useGitHubRelease } from "@/hooks/useGitHubRelease";
import { triggerDownloadConfetti } from "@/lib/confetti";
import { SITE_CONFIG } from "@/lib/config";

export default function Hero() {
  const { tagName, apkUrl, apkSizeMb, totalDownloads, publishedAt } =
    useGitHubRelease();

  return (
    <section className="relative overflow-hidden pt-28 pb-20 lg:pt-36 lg:pb-24">
      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-10 items-center">
          {/* Left Column */}
          <div className="lg:col-span-7 flex flex-col items-center lg:items-start text-center lg:text-left">
            {/* Release Sticker Pill */}
            <div className="inline-flex items-center gap-2 px-3.5 py-1.5 neo-badge bg-white dark:bg-[#1F1F1F] text-xs font-bold text-[#111111] dark:text-[#F5F2E8] mb-6">
              <img
                src="/android-chrome-192x192.png"
                alt="Wallet Manager"
                className="w-5 h-5 rounded-md border border-[#111111]"
              />
              <span>Latest Android Release:</span>
              <span className="bg-[#FFE55C] text-[#111111] border border-[#111111] font-extrabold px-2.5 py-0.5 rounded-full text-[11px] tabular-nums">
                {tagName}
              </span>
              <span className="hidden sm:inline tabular-nums text-[#4B4B4B] dark:text-[#B8B4A8]">
                • {apkSizeMb}
              </span>
            </div>

            {/* Headline */}
            <h1 className="text-4xl sm:text-5xl lg:text-6xl font-extrabold tracking-tight leading-[1.06] mb-6 text-[#111111] dark:text-[#F5F2E8]">
              Pastel-Bento clarity for your{" "}
              <span className="inline-block bg-[#FFE55C] text-[#111111] px-3 py-0.5 rounded-xl border-2 border-[#111111] shadow-[3px_3px_0px_#111111]">
                personal hisaab.
              </span>
            </h1>

            {/* Subheadline */}
            <p className="text-base sm:text-lg text-[#4B4B4B] dark:text-[#B8B4A8] leading-relaxed max-w-2xl mb-8 font-medium">
              An offline-first personal finance &amp; expense tracker for Android.
              Track Total Balance, Income, Expenses, Udhaar &amp; Savings Goals
              in a tactile Neo-Brutalist bento grid—with receipts, PDF export,
              and private Google Drive AppData backup.
            </p>

            {/* Trust Badges Trio */}
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3.5 w-full max-w-xl mb-9">
              <div className="neo-card bg-[#B8E8D2] text-[#111111] flex items-center gap-2.5 px-3.5 py-3 text-left">
                <ShieldCheck className="w-5 h-5 flex-shrink-0" />
                <div className="text-xs">
                  <div className="font-extrabold">100% Private</div>
                  <div className="text-[11px] font-medium opacity-80">Offline SQLite • No Ads</div>
                </div>
              </div>

              <div className="neo-card bg-[#D6C7FF] text-[#111111] flex items-center gap-2.5 px-3.5 py-3 text-left">
                <Cloud className="w-5 h-5 flex-shrink-0" />
                <div className="text-xs">
                  <div className="font-extrabold">Drive AppData</div>
                  <div className="text-[11px] font-medium opacity-80">Hidden Vault Backup</div>
                </div>
              </div>

              <div className="neo-card bg-[#FFEBB2] text-[#111111] flex items-center gap-2.5 px-3.5 py-3 text-left">
                <FileText className="w-5 h-5 flex-shrink-0" />
                <div className="text-xs">
                  <div className="font-extrabold">PDF &amp; Receipts</div>
                  <div className="text-[11px] font-medium opacity-80">Monthly Reports + Photos</div>
                </div>
              </div>
            </div>

            {/* Primary CTAs */}
            <div className="flex flex-col sm:flex-row items-center gap-4 w-full sm:w-auto mb-6">
              <a
                href={apkUrl}
                download="app-release.apk"
                rel="noopener noreferrer"
                onClick={() => triggerDownloadConfetti()}
                className="neo-btn w-full sm:w-auto inline-flex items-center justify-center gap-3 px-7 py-3.5 bg-[#FFE55C] text-[#111111] font-extrabold text-sm group"
                id="hero-download-btn"
              >
                <Download className="w-5 h-5 group-hover:translate-y-0.5 transition-transform" />
                <div className="text-left">
                  <div className="flex items-center gap-1.5 leading-tight">
                    <span>Download Android APK</span>
                    <span className="text-[10px] bg-white border border-[#111111] text-[#111111] font-extrabold px-2 py-0.5 rounded-full tabular-nums">
                      {tagName}
                    </span>
                  </div>
                  <div className="text-[11px] text-[#111111]/80 font-semibold tabular-nums">
                    Direct GitHub Release • {apkSizeMb} • Android 7.0+
                  </div>
                </div>
              </a>

              <a
                href={SITE_CONFIG.github.repoUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="neo-btn w-full sm:w-auto inline-flex items-center justify-center gap-2.5 px-6 py-4 bg-white dark:bg-[#1F1F1F] text-[#111111] dark:text-[#F5F2E8] font-bold text-sm"
              >
                <GithubIcon className="w-4 h-4" />
                <span>View on GitHub</span>
              </a>
            </div>

            {/* Live Release Metadata */}
            <div className="flex flex-wrap items-center justify-center lg:justify-start gap-4 text-xs font-semibold text-[#4B4B4B] dark:text-[#B8B4A8] tabular-nums">
              <span className="flex items-center gap-1.5">
                <CheckCircle2 className="w-4 h-4 text-[#0F7A4D] dark:text-[#69C9A0]" />
                {totalDownloads > 0
                  ? `${totalDownloads.toLocaleString()} verified downloads`
                  : "Verified release on GitHub"}
              </span>
              <span className="hidden sm:inline">•</span>
              <span>Updated: {publishedAt}</span>
              <span className="hidden sm:inline">•</span>
              <span>Light / Dark / System</span>
            </div>
          </div>

          {/* Right Column: Pastel-Bento Phone Mockup */}
          <div className="lg:col-span-5 relative flex items-center justify-center">
            <div className="relative z-10 w-[316px] sm:w-[338px] rounded-[36px] bg-[#111111] p-2.5 border-2 border-[#111111] shadow-[6px_6px_0px_#111111] dark:border-[#F5F2E8] dark:shadow-[6px_6px_0px_#000000]">
              <div className="w-full h-[630px] rounded-[28px] bg-[#FFFDF4] dark:bg-[#141414] overflow-hidden flex flex-col relative text-[#111111] dark:text-[#F5F2E8]">
                {/* Top Bar */}
                <div className="px-3.5 pt-4 pb-2.5 flex items-center justify-between gap-1.5">
                  <div>
                    <div className="text-[10px] font-semibold text-[#4B4B4B] dark:text-[#B8B4A8]">
                      Good Morning
                    </div>
                    <div className="text-sm font-extrabold tracking-tight">
                      Wallet Manager
                    </div>
                  </div>
                  <div className="flex items-center gap-1.5">
                    <span className="px-2 py-0.5 rounded-full bg-[#B8E8D2] border-[1.5px] border-[#111111] text-[9.5px] font-extrabold text-[#111111]">
                      Budget: SAFE
                    </span>
                    <div className="w-7 h-7 rounded-lg bg-white dark:bg-[#1F1F1F] border-[1.5px] border-[#111111] dark:border-[#F5F2E8] flex items-center justify-center">
                      <Bell className="w-3.5 h-3.5" />
                    </div>
                    <span className="px-1.5 py-0.5 rounded-full bg-white dark:bg-[#1F1F1F] border-[1.5px] border-[#111111] dark:border-[#F5F2E8] text-[9.5px] font-extrabold">
                      INR ₹
                    </span>
                  </div>
                </div>

                {/* Mustard Yellow Total Balance Hero Card */}
                <div className="mx-3.5 p-3.5 rounded-2xl bg-[#FFE55C] text-[#111111] border-2 border-[#111111] shadow-[3px_3px_0px_#111111]">
                  <div className="flex items-center justify-between mb-1">
                    <span className="text-[10px] font-extrabold tracking-wider uppercase">
                      Total Balance
                    </span>
                    <Eye className="w-4 h-4" />
                  </div>
                  <div className="text-2xl font-extrabold tracking-tight tabular-nums mb-2.5">
                    ₹1,42,850
                  </div>
                  <div className="flex items-center justify-between">
                    <span className="px-2.5 py-0.5 rounded-full bg-white border-[1.5px] border-[#111111] text-[10px] font-bold tabular-nums">
                      Today: +₹1,200
                    </span>
                    <span className="px-2.5 py-1 rounded-xl bg-white border-[1.5px] border-[#111111] shadow-[2px_2px_0px_#111111] text-[10px] font-extrabold inline-flex items-center gap-1">
                      <Plus className="w-3 h-3" />
                      Add Money
                    </span>
                  </div>
                </div>

                {/* 2x2 Pastel Bento Grid */}
                <div className="mx-3.5 mt-2.5 grid grid-cols-2 gap-2.5 text-[#111111]">
                  <div className="p-2.5 rounded-2xl bg-[#B8E8D2] border-2 border-[#111111] shadow-[3px_3px_0px_#111111]">
                    <div className="flex items-center justify-between text-[9.5px] font-extrabold uppercase">
                      <span>Income</span>
                      <ArrowDownLeft className="w-3.5 h-3.5" />
                    </div>
                    <div className="text-base font-extrabold tabular-nums mt-1">₹68.5k</div>
                    <div className="text-[9.5px] font-semibold opacity-75">This month</div>
                  </div>

                  <div className="p-2.5 rounded-2xl bg-[#FFB7B2] border-2 border-[#111111] shadow-[3px_3px_0px_#111111]">
                    <div className="flex items-center justify-between text-[9.5px] font-extrabold uppercase">
                      <span>Expenses</span>
                      <ArrowUpRight className="w-3.5 h-3.5" />
                    </div>
                    <div className="text-base font-extrabold tabular-nums mt-1">₹24.1k</div>
                    <span className="inline-block mt-0.5 px-1.5 py-0.2 rounded-full bg-white border border-[#111111] text-[9px] font-bold">
                      42% of budget
                    </span>
                  </div>

                  <div className="p-2.5 rounded-2xl bg-[#D6C7FF] border-2 border-[#111111] shadow-[3px_3px_0px_#111111]">
                    <div className="flex items-center justify-between text-[9.5px] font-extrabold uppercase">
                      <span>Udhaar</span>
                      <Handshake className="w-3.5 h-3.5" />
                    </div>
                    <div className="text-base font-extrabold tabular-nums mt-1">+₹2.5k</div>
                    <div className="text-[9.5px] font-semibold opacity-75">To receive</div>
                  </div>

                  <div className="p-2.5 rounded-2xl bg-[#FFEBB2] border-2 border-[#111111] shadow-[3px_3px_0px_#111111]">
                    <div className="flex items-center justify-between text-[9.5px] font-extrabold uppercase">
                      <span>Goals</span>
                      <PiggyBank className="w-3.5 h-3.5" />
                    </div>
                    <div className="text-base font-extrabold tabular-nums mt-1">₹75k</div>
                    <div className="mt-1.5 h-2 rounded-full bg-white border-[1.5px] border-[#111111] overflow-hidden">
                      <div className="h-full w-3/4 bg-[#B8E8D2]" />
                    </div>
                  </div>
                </div>

                {/* Recent Hisaab */}
                <div className="px-3.5 pt-3 pb-1.5 flex items-center justify-between">
                  <span className="text-xs font-extrabold">Recent Hisaab</span>
                  <span className="px-2 py-0.5 rounded-lg bg-white dark:bg-[#1F1F1F] border-[1.5px] border-[#111111] dark:border-[#F5F2E8] text-[9.5px] font-bold">
                    View All →
                  </span>
                </div>

                <div className="mx-3.5 space-y-1.5">
                  <div className="px-2.5 py-2 rounded-xl bg-white dark:bg-[#1F1F1F] border-[1.5px] border-[#111111] dark:border-[#F5F2E8] flex items-center justify-between">
                    <div className="flex items-center gap-2">
                      <div className="w-7 h-7 rounded-lg bg-[#FFB7B2] border-[1.5px] border-[#111111] text-[#111111] flex items-center justify-center">
                        <Utensils className="w-3.5 h-3.5" />
                      </div>
                      <div>
                        <div className="text-[11px] font-bold">Dinner &amp; Cafe</div>
                        <div className="text-[9px] text-[#4B4B4B] dark:text-[#B8B4A8]">UPI • 8:40 PM</div>
                      </div>
                    </div>
                    <span className="text-[11px] font-extrabold tabular-nums">-₹640</span>
                  </div>

                  <div className="px-2.5 py-2 rounded-xl bg-white dark:bg-[#1F1F1F] border-[1.5px] border-[#111111] dark:border-[#F5F2E8] flex items-center justify-between">
                    <div className="flex items-center gap-2">
                      <div className="w-7 h-7 rounded-lg bg-[#B8E8D2] border-[1.5px] border-[#111111] text-[#111111] flex items-center justify-center">
                        <Briefcase className="w-3.5 h-3.5" />
                      </div>
                      <div>
                        <div className="text-[11px] font-bold">Monthly Salary</div>
                        <div className="text-[9px] text-[#4B4B4B] dark:text-[#B8B4A8]">HDFC Bank • 10:15 AM</div>
                      </div>
                    </div>
                    <span className="text-[11px] font-extrabold text-[#0F7A4D] dark:text-[#69C9A0] tabular-nums">+₹68,500</span>
                  </div>
                </div>

                {/* 4-Tab + Center + ADD Bottom Bar */}
                <div className="mt-auto px-2 py-2 bg-white dark:bg-[#1F1F1F] border-t-2 border-[#111111] dark:border-[#F5F2E8] flex items-center justify-around">
                  <div className="flex flex-col items-center">
                    <span className="px-2 py-0.5 rounded-full bg-[#FFE55C] border border-[#111111] text-[#111111]">
                      <Home className="w-3.5 h-3.5" />
                    </span>
                    <span className="text-[8.5px] font-bold mt-0.5">Home</span>
                  </div>
                  <div className="flex flex-col items-center text-[#4B4B4B] dark:text-[#B8B4A8]">
                    <ReceiptText className="w-3.5 h-3.5" />
                    <span className="text-[8.5px] mt-0.5">Activity</span>
                  </div>
                  <div className="px-3 py-1 rounded-xl bg-[#FFE55C] border-[1.5px] border-[#111111] shadow-[2px_2px_0px_#111111] text-[#111111] font-extrabold text-[10px] flex items-center gap-0.5">
                    <Plus className="w-3 h-3" />
                    <span>ADD</span>
                  </div>
                  <div className="flex flex-col items-center text-[#4B4B4B] dark:text-[#B8B4A8]">
                    <PieChart className="w-3.5 h-3.5" />
                    <span className="text-[8.5px] mt-0.5">Insights</span>
                  </div>
                  <div className="flex flex-col items-center text-[#4B4B4B] dark:text-[#B8B4A8]">
                    <LayoutGrid className="w-3.5 h-3.5" />
                    <span className="text-[8.5px] mt-0.5">More</span>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
