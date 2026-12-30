"use client";

import { useState } from "react";
import Link from "next/link";
import { Download, ShieldCheck, Mail } from "lucide-react";
import { GithubIcon } from "@/components/icons/GithubIcon";
import { useGitHubRelease } from "@/hooks/useGitHubRelease";
import { triggerDownloadConfetti } from "@/lib/confetti";
import { SITE_CONFIG } from "@/lib/config";
import PrivacyModal from "./PrivacyModal";

export default function Footer() {
  const { tagName, apkUrl, apkSizeMb } = useGitHubRelease();
  const [privacyOpen, setPrivacyOpen] = useState(false);

  return (
    <footer className="bg-white dark:bg-[#060911] border-t border-[#E8E6E1] dark:border-[#1F2937] pt-14 pb-28 sm:py-14 text-[#6B7280] dark:text-[#9CA3AF] transition-colors duration-200">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 md:grid-cols-12 gap-10 pb-10 border-b border-[#E8E6E1] dark:border-[#1F2937]">
          {/* Brand */}
          <div className="md:col-span-5">
            <div className="flex items-center gap-2.5 mb-3">
              <img
                src="/android-chrome-192x192.png"
                alt="Wallet Manager"
                className="w-9 h-9 rounded-xl shadow-editorial-sm"
              />
              <span className="font-extrabold text-lg text-[#111318] dark:text-[#F9FAFB]">
                Wallet Manager
              </span>
              <span className="inline-flex items-center gap-1 text-[10px] font-semibold px-2 py-0.5 rounded-full bg-[#10B981]/10 text-[#10B981] border border-[#10B981]/25">
                <ShieldCheck className="w-3 h-3" />
                MIT Open Source
              </span>
            </div>
            <p className="text-sm text-[#6B7280] dark:text-[#9CA3AF] max-w-sm leading-relaxed">
              Offline-first personal finance &amp; expense tracker for Android,
              crafted in a calm editorial design.
            </p>
          </div>

          {/* Contact & Support */}
          <div className="md:col-span-3 space-y-2.5 text-sm">
            <div className="text-xs font-bold uppercase tracking-wider text-[#111318] dark:text-[#F9FAFB] mb-3">
              Contact &amp; Support
            </div>
            <div>
              <a
                href={`mailto:${SITE_CONFIG.supportEmail}?subject=Wallet%20Manager%20Support`}
                className="hover:text-[#D99B26] transition-colors inline-flex items-center gap-1.5"
              >
                <Mail className="w-3.5 h-3.5" />
                <span>{SITE_CONFIG.supportEmail}</span>
              </a>
            </div>
            <div>
              <a
                href={SITE_CONFIG.github.issuesUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="hover:text-[#D99B26] transition-colors inline-flex items-center gap-1.5"
              >
                <GithubIcon className="w-3.5 h-3.5" />
                <span>GitHub Issues</span>
              </a>
            </div>
            <div>
              <a
                href={SITE_CONFIG.github.repoUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="hover:text-[#D99B26] transition-colors"
              >
                Source Repository
              </a>
            </div>
            <div>
              <a
                href={SITE_CONFIG.github.releasesUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="hover:text-[#D99B26] transition-colors"
              >
                All Releases
              </a>
            </div>
          </div>

          {/* Download & Legal */}
          <div className="md:col-span-4 space-y-3">
            <div className="text-xs font-bold uppercase tracking-wider text-[#111318] dark:text-[#F9FAFB]">
              Latest Android Build
            </div>
            <a
              href={apkUrl}
              download="app-release.apk"
              onClick={() => triggerDownloadConfetti()}
              className="flex items-center justify-between px-4 py-3 rounded-2xl bg-[#F8F7F4] dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] hover:border-[#D99B26]/50 transition-colors"
            >
              <div className="flex items-center gap-2.5">
                <Download className="w-4 h-4 text-[#D99B26]" />
                <span className="text-sm font-bold text-[#111318] dark:text-[#F9FAFB]">
                  Download APK
                </span>
              </div>
              <span className="text-xs font-semibold text-[#D99B26] tabular-nums">
                {tagName} • {apkSizeMb}
              </span>
            </a>

            <div className="flex flex-wrap items-center gap-4 text-xs pt-2">
              <Link href="/privacy" className="hover:text-[#D99B26] transition-colors">
                Privacy Policy
              </Link>
              <Link href="/terms" className="hover:text-[#D99B26] transition-colors">
                Terms &amp; Conditions
              </Link>
              <button
                onClick={() => setPrivacyOpen(true)}
                className="hover:text-[#D99B26] transition-colors"
              >
                Privacy Summary
              </button>
            </div>
          </div>
        </div>

        <div className="pt-8 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs text-[#6B7280] dark:text-[#9CA3AF]">
          <div>
            © {new Date().getFullYear()} Wallet Manager • Built by{" "}
            <a
              href={SITE_CONFIG.portfolioUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="text-[#D99B26] hover:underline font-semibold"
            >
              {SITE_CONFIG.author}
            </a>
          </div>
          <div>100% Offline-First • Zero Telemetry</div>
        </div>
      </div>

      <PrivacyModal isOpen={privacyOpen} onClose={() => setPrivacyOpen(false)} />
    </footer>
  );
}
