"use client";

import { useState } from "react";
import Link from "next/link";
import {
  Download,
  Menu,
  X,
  ShieldCheck,
  Sun,
  Moon,
  Monitor,
} from "lucide-react";
import { GithubIcon } from "@/components/icons/GithubIcon";
import { useGitHubRelease } from "@/hooks/useGitHubRelease";
import { useTheme } from "@/hooks/useTheme";
import { triggerDownloadConfetti } from "@/lib/confetti";
import { SITE_CONFIG } from "@/lib/config";

export default function Navbar() {
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const { tagName, apkUrl, apkSizeMb } = useGitHubRelease();
  const { theme, cycleTheme } = useTheme();

  const navLinks = [
    { name: "Features", href: "#features" },
    { name: "Preview", href: "#screenshots" },
    { name: "Drive Sync", href: "#sync" },
    { name: "Security", href: "#security" },
    { name: "Install", href: "#install" },
    { name: "FAQ", href: "#faq" },
  ];

  const ThemeIcon =
    theme === "light" ? Sun : theme === "dark" ? Moon : Monitor;
  const themeLabel =
    theme === "light" ? "Light" : theme === "dark" ? "Dark" : "System";

  return (
    <header className="fixed top-0 left-0 right-0 z-50 px-3 sm:px-6 pt-3 sm:pt-4 pointer-events-none">
      <div className="pointer-events-auto max-w-6xl mx-auto neo-card bg-white dark:bg-[#1F1F1F] px-4 sm:px-5 py-2.5 flex items-center justify-between">
        {/* Logo & Brand */}
        <Link
          href="/"
          className="flex items-center gap-2.5 group focus:outline-none"
        >
          <img
            src="/android-chrome-192x192.png"
            alt="Wallet Manager"
            className="w-9 h-9 rounded-xl border-2 border-[#111111] dark:border-[#F5F2E8]"
          />
          <div className="flex items-center gap-2">
            <span className="font-bold text-base tracking-tight text-[#111111] dark:text-[#F5F2E8]">
              Wallet Manager
            </span>
            <span className="hidden md:inline-flex items-center gap-1 text-[11px] font-bold tracking-wide uppercase px-2.5 py-0.5 neo-badge bg-[#B8E8D2] text-[#111111]">
              <ShieldCheck className="w-3 h-3" />
              Offline
            </span>
          </div>
        </Link>

        {/* Desktop Navigation Links */}
        <nav className="hidden lg:flex items-center gap-6">
          {navLinks.map((link) => (
            <a
              key={link.name}
              href={link.href}
              className="text-xs font-bold text-[#4B4B4B] dark:text-[#B8B4A8] hover:text-[#111111] dark:hover:text-[#F5F2E8] transition-colors"
            >
              {link.name}
            </a>
          ))}
        </nav>

        {/* Action CTAs */}
        <div className="hidden sm:flex items-center gap-2.5">
          <button
            type="button"
            onClick={cycleTheme}
            title={`Theme: ${themeLabel} (click to switch)`}
            aria-label={`Switch theme (current: ${themeLabel})`}
            className="neo-btn min-h-[38px] flex items-center gap-1.5 px-3 py-1.5 text-xs font-bold bg-[#FFFDF4] dark:bg-[#141414] text-[#111111] dark:text-[#F5F2E8]"
          >
            <ThemeIcon className="w-3.5 h-3.5" />
            <span className="hidden md:inline">{themeLabel}</span>
          </button>

          <a
            href={SITE_CONFIG.github.repoUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="neo-btn min-h-[38px] flex items-center gap-1.5 px-3.5 py-1.5 text-xs font-bold bg-white dark:bg-[#1F1F1F] text-[#111111] dark:text-[#F5F2E8]"
            title="View on GitHub"
            aria-label="View source code on GitHub"
          >
            <GithubIcon className="w-3.5 h-3.5" />
            <span>GitHub</span>
          </a>

          <a
            href={apkUrl}
            download="app-release.apk"
            rel="noopener noreferrer"
            onClick={() => triggerDownloadConfetti()}
            aria-label={`Download Wallet Manager APK ${tagName}`}
            className="neo-btn min-h-[38px] flex items-center gap-2 px-4 py-1.5 bg-[#FFE55C] text-[#111111] font-bold text-xs"
          >
            <Download className="w-3.5 h-3.5" />
            <span>Download APK</span>
            <span className="text-[10px] bg-white border border-[#111111] text-[#111111] font-extrabold px-1.5 py-0.5 rounded-full tabular-nums">
              {tagName}
            </span>
          </a>
        </div>

        {/* Mobile Actions */}
        <div className="flex sm:hidden items-center gap-2">
          <button
            type="button"
            onClick={cycleTheme}
            aria-label={`Switch theme (current: ${themeLabel})`}
            className="neo-btn min-w-[38px] min-h-[38px] flex items-center justify-center bg-[#FFFDF4] dark:bg-[#141414] text-[#111111] dark:text-[#F5F2E8]"
          >
            <ThemeIcon className="w-4 h-4" />
          </button>
          <button
            onClick={() => setMobileMenuOpen(!mobileMenuOpen)}
            className="neo-btn min-w-[38px] min-h-[38px] flex items-center justify-center bg-[#FFE55C] text-[#111111]"
            aria-label="Toggle Menu"
          >
            {mobileMenuOpen ? <X className="w-5 h-5" /> : <Menu className="w-5 h-5" />}
          </button>
        </div>
      </div>

      {/* Mobile Dropdown Panel */}
      {mobileMenuOpen && (
        <div className="pointer-events-auto sm:hidden mt-2 max-w-6xl mx-auto neo-card bg-white dark:bg-[#1F1F1F] p-4">
          <div className="flex flex-col gap-1.5">
            {navLinks.map((link) => (
              <a
                key={link.name}
                href={link.href}
                onClick={() => setMobileMenuOpen(false)}
                className="px-4 py-2.5 text-sm font-bold text-[#111111] dark:text-[#F5F2E8] rounded-xl hover:bg-[#FFE55C]/30 transition-colors"
              >
                {link.name}
              </a>
            ))}
            <div className="h-[1.5px] bg-[#111111] dark:bg-[#F5F2E8] my-2" />
            <a
              href={apkUrl}
              download="app-release.apk"
              onClick={() => {
                triggerDownloadConfetti();
                setMobileMenuOpen(false);
              }}
              className="neo-btn w-full flex items-center justify-center gap-2 py-3 bg-[#FFE55C] text-[#111111] font-bold text-sm"
            >
              <Download className="w-4 h-4" />
              <span>Download APK ({tagName} • {apkSizeMb})</span>
            </a>
            <a
              href={SITE_CONFIG.github.repoUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="neo-btn w-full flex items-center justify-center gap-2 py-2.5 bg-white dark:bg-[#141414] text-[#111111] dark:text-[#F5F2E8] font-bold text-xs mt-1"
            >
              <GithubIcon className="w-4 h-4" />
              <span>View Source on GitHub</span>
            </a>
          </div>
        </div>
      )}
    </header>
  );
}
