"use client";

import { useState, useEffect } from "react";
import Link from "next/link";
import {
  Wallet,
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
  const [isScrolled, setIsScrolled] = useState(false);
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);
  const { tagName, apkUrl, apkSizeMb } = useGitHubRelease();
  const { theme, cycleTheme } = useTheme();

  useEffect(() => {
    const handleScroll = () => {
      setIsScrolled(window.scrollY > 20);
    };
    window.addEventListener("scroll", handleScroll);
    return () => window.removeEventListener("scroll", handleScroll);
  }, []);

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
      <div
        className={`pointer-events-auto max-w-6xl mx-auto rounded-full transition-all duration-300 px-4 sm:px-6 py-2.5 flex items-center justify-between border ${
          isScrolled
            ? "bg-white/90 dark:bg-[#111827]/90 backdrop-blur-xl border-[#E8E6E1] dark:border-[#1F2937] shadow-editorial-md"
            : "bg-white/80 dark:bg-[#111827]/75 backdrop-blur-lg border-[#E8E6E1] dark:border-[#1F2937] shadow-editorial-sm"
        }`}
      >
        {/* Logo & Brand */}
        <Link
          href="/"
          className="flex items-center gap-2.5 group focus:outline-none"
        >
          <div className="w-9 h-9 rounded-full bg-[#D99B26] flex items-center justify-center shadow-glow-amber group-hover:scale-105 transition-transform duration-200">
            <Wallet className="w-4 h-4 text-white" />
          </div>
          <div className="flex items-center gap-2">
            <span className="font-bold text-base tracking-tight text-[#111318] dark:text-[#F9FAFB]">
              Wallet Manager
            </span>
            <span className="hidden md:inline-flex items-center gap-1 text-[10px] font-semibold tracking-wider uppercase px-2 py-0.5 rounded-full bg-[#10B981]/10 text-[#10B981] border border-[#10B981]/25">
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
              className="text-xs font-semibold text-[#6B7280] dark:text-[#9CA3AF] hover:text-[#111318] dark:hover:text-[#F9FAFB] transition-colors"
            >
              {link.name}
            </a>
          ))}
        </nav>

        {/* Action CTAs */}
        <div className="hidden sm:flex items-center gap-2">
          <button
            type="button"
            onClick={cycleTheme}
            title={`Theme: ${themeLabel} (click to switch)`}
            aria-label={`Switch theme (current: ${themeLabel})`}
            className="min-h-[38px] flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold rounded-full bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-[#111318] dark:text-[#F9FAFB] hover:border-[#D99B26]/50 transition-all"
          >
            <ThemeIcon className="w-3.5 h-3.5 text-[#D99B26]" />
            <span className="hidden md:inline">{themeLabel}</span>
          </button>

          <a
            href={SITE_CONFIG.github.repoUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="min-h-[38px] flex items-center gap-1.5 px-3.5 py-1.5 text-xs font-semibold rounded-full bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-[#111318] dark:text-[#F9FAFB] hover:border-[#D99B26]/50 transition-all"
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
            className="min-h-[38px] flex items-center gap-2 px-4 py-1.5 rounded-full bg-[#D99B26] hover:bg-[#C4881B] text-white font-bold text-xs shadow-glow-amber active:scale-95 transition-all duration-200"
          >
            <Download className="w-3.5 h-3.5" />
            <span>Download APK</span>
            <span className="text-[10px] bg-black/15 text-white font-extrabold px-1.5 py-0.5 rounded-full tabular-nums">
              {tagName}
            </span>
          </a>
        </div>

        {/* Mobile Actions */}
        <div className="flex sm:hidden items-center gap-1.5">
          <button
            type="button"
            onClick={cycleTheme}
            aria-label={`Switch theme (current: ${themeLabel})`}
            className="min-w-[38px] min-h-[38px] flex items-center justify-center rounded-full bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-[#D99B26]"
          >
            <ThemeIcon className="w-4 h-4" />
          </button>
          <button
            onClick={() => setMobileMenuOpen(!mobileMenuOpen)}
            className="min-w-[38px] min-h-[38px] flex items-center justify-center rounded-full bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-[#111318] dark:text-[#F9FAFB]"
            aria-label="Toggle Menu"
          >
            {mobileMenuOpen ? <X className="w-5 h-5" /> : <Menu className="w-5 h-5" />}
          </button>
        </div>
      </div>

      {/* Mobile Dropdown Panel */}
      {mobileMenuOpen && (
        <div className="pointer-events-auto sm:hidden mt-2 max-w-6xl mx-auto rounded-3xl bg-white/95 dark:bg-[#111827]/95 backdrop-blur-xl border border-[#E8E6E1] dark:border-[#1F2937] p-4 shadow-editorial-md">
          <div className="flex flex-col gap-1.5">
            {navLinks.map((link) => (
              <a
                key={link.name}
                href={link.href}
                onClick={() => setMobileMenuOpen(false)}
                className="px-4 py-2.5 text-sm font-semibold text-[#111318] dark:text-[#F9FAFB] rounded-2xl hover:bg-[#F8F7F4] dark:hover:bg-[#1F2937] transition-colors"
              >
                {link.name}
              </a>
            ))}
            <div className="h-px bg-[#E8E6E1] dark:bg-[#1F2937] my-2" />
            <a
              href={apkUrl}
              download="app-release.apk"
              onClick={() => {
                triggerDownloadConfetti();
                setMobileMenuOpen(false);
              }}
              className="w-full flex items-center justify-center gap-2 py-3 rounded-full bg-[#D99B26] text-white font-bold text-sm shadow-glow-amber"
            >
              <Download className="w-4 h-4" />
              <span>Download APK ({tagName} • {apkSizeMb})</span>
            </a>
            <a
              href={SITE_CONFIG.github.repoUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="w-full flex items-center justify-center gap-2 py-2.5 rounded-full bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-[#111318] dark:text-[#F9FAFB] font-semibold text-xs mt-1"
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
