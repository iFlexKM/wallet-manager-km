"use client";

import {
  Download,
  ShieldCheck,
  Cloud,
  FileText,
  CheckCircle2,
  Plus,
  TrendingUp,
  LayoutGrid,
  Wallet,
  Target,
  SlidersHorizontal,
  Utensils,
  Briefcase,
  CalendarClock,
  ArrowUpRight,
  ArrowDownRight,
} from "lucide-react";
import { GithubIcon } from "@/components/icons/GithubIcon";
import { useGitHubRelease } from "@/hooks/useGitHubRelease";
import { triggerDownloadConfetti } from "@/lib/confetti";
import { SITE_CONFIG } from "@/lib/config";

export default function Hero() {
  const { tagName, apkUrl, apkSizeMb, totalDownloads, publishedAt } =
    useGitHubRelease();

  return (
    <section className="relative overflow-hidden pt-28 pb-20 lg:pt-36 lg:pb-28 bg-[#F8F7F4] dark:bg-[#090D16] text-[#111318] dark:text-[#F9FAFB] transition-colors duration-200">
      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-12 lg:gap-10 items-center">
          {/* Left Column */}
          <div className="lg:col-span-7 flex flex-col items-center lg:items-start text-center lg:text-left">
            {/* Release Pill */}
            <div className="inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] text-xs font-semibold text-[#6B7280] dark:text-[#9CA3AF] mb-6 shadow-editorial-sm">
              <img
                src="/android-chrome-192x192.png"
                alt="Wallet Manager"
                className="w-5 h-5 rounded-md"
              />
              <span>Latest Android Release:</span>
              <span className="bg-[#D99B26]/15 text-[#D99B26] border border-[#D99B26]/30 font-bold px-2.5 py-0.5 rounded-full text-[11px] tabular-nums">
                {tagName}
              </span>
              <span className="hidden sm:inline tabular-nums">• {apkSizeMb}</span>
            </div>

            {/* Headline */}
            <h1 className="text-4xl sm:text-5xl lg:text-6xl font-extrabold tracking-tight leading-[1.08] mb-6 text-[#111318] dark:text-[#F9FAFB]">
              Editorial clarity for your{" "}
              <span className="text-[#D99B26]">personal finances.</span>
            </h1>

            {/* Subheadline */}
            <p className="text-base sm:text-lg text-[#6B7280] dark:text-[#9CA3AF] leading-relaxed max-w-2xl mb-8">
              An offline-first personal finance &amp; expense tracker built for
              focus. Track Net Cash Flow across Week, Month &amp; Year, manage
              Recurring EMIs, Savings Goals &amp; Udhaar, attach offline receipts,
              and export Monthly PDF summaries—with zero ads or tracking.
            </p>

            {/* Trust Badges Trio */}
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-3 w-full max-w-xl mb-9">
              <div className="flex items-center gap-2.5 px-3.5 py-3 rounded-2xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] text-left shadow-editorial-sm">
                <ShieldCheck className="w-5 h-5 text-[#10B981] flex-shrink-0" />
                <div className="text-xs">
                  <div className="font-bold text-[#111318] dark:text-[#F9FAFB]">100% Private</div>
                  <div className="text-[#6B7280] dark:text-[#9CA3AF] text-[11px]">Offline SQLite • No Ads</div>
                </div>
              </div>

              <div className="flex items-center gap-2.5 px-3.5 py-3 rounded-2xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] text-left shadow-editorial-sm">
                <Cloud className="w-5 h-5 text-[#D99B26] flex-shrink-0" />
                <div className="text-xs">
                  <div className="font-bold text-[#111318] dark:text-[#F9FAFB]">Drive AppData</div>
                  <div className="text-[#6B7280] dark:text-[#9CA3AF] text-[11px]">Hidden Vault Backup</div>
                </div>
              </div>

              <div className="flex items-center gap-2.5 px-3.5 py-3 rounded-2xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] text-left shadow-editorial-sm">
                <FileText className="w-5 h-5 text-[#10B981] flex-shrink-0" />
                <div className="text-xs">
                  <div className="font-bold text-[#111318] dark:text-[#F9FAFB]">PDF &amp; Receipts</div>
                  <div className="text-[#6B7280] dark:text-[#9CA3AF] text-[11px]">Monthly Reports + Photos</div>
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
                className="w-full sm:w-auto inline-flex items-center justify-center gap-3 px-7 py-3.5 rounded-full bg-[#D99B26] hover:bg-[#C4881B] text-white font-extrabold text-sm shadow-glow-amber active:scale-95 transition-all duration-200 group"
                id="hero-download-btn"
              >
                <Download className="w-5 h-5 group-hover:translate-y-0.5 transition-transform" />
                <div className="text-left">
                  <div className="flex items-center gap-1.5 leading-tight">
                    <span>Download Android APK</span>
                    <span className="text-[10px] bg-black/15 text-white font-extrabold px-2 py-0.5 rounded-full tabular-nums">
                      {tagName}
                    </span>
                  </div>
                  <div className="text-[11px] text-white/85 font-semibold tabular-nums">
                    Direct GitHub Release • {apkSizeMb} • Android 7.0+
                  </div>
                </div>
              </a>

              <a
                href={SITE_CONFIG.github.repoUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="w-full sm:w-auto inline-flex items-center justify-center gap-2.5 px-6 py-4 rounded-full bg-white dark:bg-[#111827] hover:border-[#D99B26]/50 border border-[#E8E6E1] dark:border-[#1F2937] text-[#111318] dark:text-[#F9FAFB] font-semibold text-sm transition-all shadow-editorial-sm"
              >
                <GithubIcon className="w-4 h-4" />
                <span>View on GitHub</span>
              </a>
            </div>

            {/* Live Release Metadata */}
            <div className="flex flex-wrap items-center justify-center lg:justify-start gap-4 text-xs text-[#6B7280] dark:text-[#9CA3AF] tabular-nums">
              <span className="flex items-center gap-1.5">
                <CheckCircle2 className="w-4 h-4 text-[#10B981]" />
                {totalDownloads > 0
                  ? `${totalDownloads.toLocaleString()} verified downloads`
                  : "Verified release on GitHub"}
              </span>
              <span className="hidden sm:inline">•</span>
              <span>Updated: {publishedAt}</span>
              <span className="hidden sm:inline">•</span>
              <span>System / Light / Dark</span>
            </div>
          </div>

          {/* Right Column: Sikka-Inspired Editorial Phone Mockup */}
          <div className="lg:col-span-5 relative flex items-center justify-center">
            {/* Phone Frame */}
            <div className="relative z-10 w-[310px] sm:w-[334px] rounded-[42px] bg-[#111318] p-2.5 shadow-phone-frame dark:shadow-phone-dark border border-[#E8E6E1] dark:border-[#1F2937]">
              <div className="w-full h-[620px] rounded-[34px] bg-[#F8F7F4] dark:bg-[#090D16] overflow-hidden flex flex-col relative transition-colors duration-200">
                {/* Status Bar */}
                <div className="flex items-center justify-between px-6 pt-3 pb-2 text-[10px] font-semibold text-[#6B7280] dark:text-[#9CA3AF]">
                  <span>9:41</span>
                  <div className="w-16 h-4 rounded-full bg-[#111318] dark:bg-black border border-black/10 dark:border-white/10" />
                  <span>5G</span>
                </div>

                {/* App Header */}
                <div className="px-4 pt-1 pb-2 flex items-center justify-between">
                  <div>
                    <div className="text-[11px] font-semibold uppercase tracking-wider text-[#6B7280] dark:text-[#9CA3AF]">
                      Net Cash Flow
                    </div>
                    <div className="text-xl font-extrabold text-[#111318] dark:text-[#F9FAFB] tracking-tight tabular-nums">
                      +₹44,320
                    </div>
                  </div>
                  {/* Week / Month / Year */}
                  <div className="inline-flex p-0.5 rounded-full bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] text-[9.5px] font-bold">
                    <span className="px-2 py-1 text-[#6B7280] dark:text-[#9CA3AF]">W</span>
                    <span className="px-2 py-1 rounded-full bg-[#D99B26] text-white">M</span>
                    <span className="px-2 py-1 text-[#6B7280] dark:text-[#9CA3AF]">Y</span>
                  </div>
                </div>

                {/* In vs Out Side-by-Side Cards */}
                <div className="mx-3.5 mt-1 grid grid-cols-2 gap-2.5 tabular-nums">
                  <div className="p-3 rounded-2xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937]">
                    <div className="flex items-center justify-between text-[10px] text-[#6B7280] dark:text-[#9CA3AF] mb-1">
                      <span>In (Income)</span>
                      <ArrowUpRight className="w-3.5 h-3.5 text-[#10B981]" />
                    </div>
                    <div className="text-sm font-extrabold text-[#10B981]">+₹68,500</div>
                  </div>
                  <div className="p-3 rounded-2xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937]">
                    <div className="flex items-center justify-between text-[10px] text-[#6B7280] dark:text-[#9CA3AF] mb-1">
                      <span>Out (Expense)</span>
                      <ArrowDownRight className="w-3.5 h-3.5 text-[#EF4444]" />
                    </div>
                    <div className="text-sm font-extrabold text-[#EF4444]">-₹24,180</div>
                  </div>
                </div>

                {/* Coming Up Recurring Card */}
                <div className="mx-3.5 mt-2.5 p-3 rounded-2xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937]">
                  <div className="flex items-center justify-between mb-2">
                    <span className="text-[10px] font-bold uppercase tracking-wider text-[#6B7280] dark:text-[#9CA3AF] flex items-center gap-1">
                      <CalendarClock className="w-3 h-3 text-[#D99B26]" />
                      Coming Up
                    </span>
                    <span className="text-[10px] font-semibold text-[#D99B26]">In 2 days</span>
                  </div>
                  <div className="flex items-center justify-between">
                    <div>
                      <div className="text-xs font-bold text-[#111318] dark:text-[#F9FAFB]">Home Fiber EMI</div>
                      <div className="text-[10px] text-[#6B7280] dark:text-[#9CA3AF]">Monthly • Auto-reminder 8 PM</div>
                    </div>
                    <span className="text-xs font-extrabold text-[#EF4444] tabular-nums">-₹999</span>
                  </div>
                </div>

                {/* Recent Activity */}
                <div className="px-4 pt-3 pb-1 flex items-center justify-between">
                  <span className="text-[11px] font-bold text-[#111318] dark:text-[#F9FAFB]">Recent Activity</span>
                  <span className="text-[10px] font-semibold text-[#6B7280] dark:text-[#9CA3AF]">TODAY</span>
                </div>

                <div className="mx-3.5 rounded-2xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] divide-y divide-[#E8E6E1] dark:divide-[#1F2937]">
                  <div className="px-3 py-2.5 flex items-center justify-between">
                    <div className="flex items-center gap-2.5">
                      <div className="w-8 h-8 rounded-xl bg-[#EF4444]/10 text-[#EF4444] flex items-center justify-center">
                        <Utensils className="w-3.5 h-3.5" />
                      </div>
                      <div>
                        <div className="text-[11.5px] font-semibold text-[#111318] dark:text-[#F9FAFB]">Dinner &amp; Cafe</div>
                        <span className="text-[9.5px] text-[#6B7280] dark:text-[#9CA3AF]">UPI • Receipt attached</span>
                      </div>
                    </div>
                    <span className="text-xs font-bold text-[#EF4444] tabular-nums">-₹640</span>
                  </div>

                  <div className="px-3 py-2.5 flex items-center justify-between">
                    <div className="flex items-center gap-2.5">
                      <div className="w-8 h-8 rounded-xl bg-[#10B981]/10 text-[#10B981] flex items-center justify-center">
                        <Briefcase className="w-3.5 h-3.5" />
                      </div>
                      <div>
                        <div className="text-[11.5px] font-semibold text-[#111318] dark:text-[#F9FAFB]">Monthly Salary</div>
                        <span className="text-[9.5px] text-[#6B7280] dark:text-[#9CA3AF]">HDFC Bank</span>
                      </div>
                    </div>
                    <span className="text-xs font-bold text-[#10B981] tabular-nums">+₹68,500</span>
                  </div>
                </div>

                {/* Minimal 4-Tab + Centered Amber + Bottom Bar */}
                <div className="mt-auto mx-3 mb-3 px-3 py-2 rounded-2xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] flex items-center justify-around">
                  <div className="flex flex-col items-center text-[#D99B26]">
                    <LayoutGrid className="w-4 h-4" />
                    <span className="text-[8.5px] font-bold mt-0.5">Home</span>
                  </div>
                  <div className="flex flex-col items-center text-[#6B7280] dark:text-[#9CA3AF]">
                    <TrendingUp className="w-4 h-4" />
                    <span className="text-[8.5px] mt-0.5">Activity</span>
                  </div>
                  <div className="w-9 h-9 rounded-full bg-[#D99B26] text-white flex items-center justify-center shadow-glow-amber">
                    <Plus className="w-5 h-5" />
                  </div>
                  <div className="flex flex-col items-center text-[#6B7280] dark:text-[#9CA3AF]">
                    <Target className="w-4 h-4" />
                    <span className="text-[8.5px] mt-0.5">Goals</span>
                  </div>
                  <div className="flex flex-col items-center text-[#6B7280] dark:text-[#9CA3AF]">
                    <SlidersHorizontal className="w-4 h-4" />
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
