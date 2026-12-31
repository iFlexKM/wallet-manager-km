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
    <footer className="bg-white dark:bg-[#1F1F1F] border-t-2 border-[#111111] dark:border-[#F5F2E8] pt-14 pb-28 sm:py-14 text-[#4B4B4B] dark:text-[#B8B4A8]">
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 md:grid-cols-12 gap-10 pb-10 border-b-[1.5px] border-[#111111] dark:border-[#F5F2E8]">
          {/* Brand */}
          <div className="md:col-span-5">
            <div className="flex items-center gap-2.5 mb-3">
              <img
                src="/android-chrome-192x192.png"
                alt="Wallet Manager"
                className="w-9 h-9 rounded-xl border-2 border-[#111111] dark:border-[#F5F2E8]"
              />
              <span className="font-extrabold text-lg text-[#111111] dark:text-[#F5F2E8]">
                Wallet Manager
              </span>
              <span className="inline-flex items-center gap-1 text-[10px] font-extrabold px-2.5 py-0.5 neo-badge bg-[#B8E8D2] text-[#111111]">
                <ShieldCheck className="w-3 h-3" />
                MIT Open Source
              </span>
            </div>
            <p className="text-sm max-w-sm leading-relaxed font-medium">
              Offline-first personal finance &amp; expense tracker for Android,
              designed with the calm, minimalist Quiet Ledger system.
            </p>
          </div>

          {/* Contact & Support */}
          <div className="md:col-span-3 space-y-2.5 text-sm font-semibold">
            <div className="text-xs font-extrabold uppercase tracking-wider text-[#111111] dark:text-[#F5F2E8] mb-3">
              Contact &amp; Support
            </div>
            <div>
              <a
                href={`mailto:${SITE_CONFIG.supportEmail}?subject=Wallet%20Manager%20Support`}
                className="hover:text-[#111111] dark:hover:text-[#FFE55C] transition-colors inline-flex items-center gap-1.5"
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
                className="hover:text-[#111111] dark:hover:text-[#FFE55C] transition-colors inline-flex items-center gap-1.5"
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
                className="hover:text-[#111111] dark:hover:text-[#FFE55C] transition-colors"
              >
                Source Repository
              </a>
            </div>
            <div>
              <a
                href={SITE_CONFIG.github.releasesUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="hover:text-[#111111] dark:hover:text-[#FFE55C] transition-colors"
              >
                All Releases
              </a>
            </div>
          </div>

          {/* Download & Legal */}
          <div className="md:col-span-4 space-y-3">
            <div className="text-xs font-extrabold uppercase tracking-wider text-[#111111] dark:text-[#F5F2E8]">
              Latest Android Build
            </div>
            <a
              href={apkUrl}
              download="app-release.apk"
              onClick={() => triggerDownloadConfetti()}
              className="neo-btn flex items-center justify-between px-4 py-3 bg-[#FFE55C] text-[#111111]"
            >
              <div className="flex items-center gap-2.5">
                <Download className="w-4 h-4" />
                <span className="text-sm font-extrabold">Download APK</span>
              </div>
              <span className="text-xs font-extrabold tabular-nums">
                {tagName} • {apkSizeMb}
              </span>
            </a>

            <div className="flex flex-wrap items-center gap-4 text-xs font-bold pt-2">
              <Link href="/privacy" className="hover:underline">
                Privacy Policy
              </Link>
              <Link href="/terms" className="hover:underline">
                Terms &amp; Conditions
              </Link>
              <button
                onClick={() => setPrivacyOpen(true)}
                className="hover:underline"
              >
                Privacy Summary
              </button>
            </div>
          </div>
        </div>

        <div className="pt-8 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs font-semibold">
          <div>
            © {new Date().getFullYear()} Wallet Manager • Built by{" "}
            <a
              href={SITE_CONFIG.portfolioUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="text-[#111111] dark:text-[#FFE55C] underline font-extrabold"
            >
              {SITE_CONFIG.author}
            </a>
          </div>
          <div>Offline-first · No ads or SMS reading</div>
        </div>
      </div>

      <PrivacyModal isOpen={privacyOpen} onClose={() => setPrivacyOpen(false)} />
    </footer>
  );
}
