"use client";

import { Download, Smartphone, HelpCircle } from "lucide-react";
import { useGitHubRelease } from "@/hooks/useGitHubRelease";
import { triggerDownloadConfetti } from "@/lib/confetti";

const steps = [
  {
    num: "01",
    title: "Download Official APK",
    desc: "Tap the Direct APK button to download the signed app-release.apk directly from GitHub Releases.",
    bg: "bg-[#FFE55C] dark:bg-[#D8BE3D] text-[#111111]",
  },
  {
    num: "02",
    title: "Allow Browser Install",
    desc: "When Android prompts, enable 'Install unknown apps' once for your browser. The APK is signed and verifiable.",
    bg: "bg-[#D6C7FF] dark:bg-[#3E3166] text-[#111111] dark:text-[#F5F2E8]",
  },
  {
    num: "03",
    title: "Start Tracking Offline",
    desc: "Sign in with Email/Google or tap Continue Offline. Your default Cash account is ready out of the box.",
    bg: "bg-[#B8E8D2] dark:bg-[#285944] text-[#111111] dark:text-[#F5F2E8]",
  },
];

export default function InstallationGuide() {
  const { tagName, apkUrl, apkSizeMb } = useGitHubRelease();

  return (
    <section
      id="install"
      className="relative py-20 lg:py-24 border-t-2 border-[#111111] dark:border-[#F5F2E8]"
    >
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="text-center max-w-2xl mx-auto mb-14">
          <div className="inline-flex items-center gap-1.5 px-3.5 py-1 neo-badge bg-[#FFE55C] text-[#111111] text-xs font-extrabold uppercase tracking-wider mb-4">
            <Smartphone className="w-3.5 h-3.5" />
            2-Minute Setup
          </div>
          <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111111] dark:text-[#F5F2E8] tracking-tight mb-4">
            Install on Android in 3 simple steps
          </h2>
          <p className="text-[#4B4B4B] dark:text-[#B8B4A8] text-base font-medium">
            Future updates install directly inside the app via the built-in
            GitHub Releases OTA updater.
          </p>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-3 gap-6 mb-12">
          {steps.map((s) => (
            <div key={s.num} className={`neo-card p-7 ${s.bg}`}>
              <span className="inline-block px-2.5 py-0.5 rounded-lg bg-white border-[1.5px] border-[#111111] text-[#111111] text-lg font-extrabold tabular-nums">
                {s.num}
              </span>
              <h3 className="text-lg font-extrabold mt-4 mb-2">{s.title}</h3>
              <p className="text-sm opacity-85 leading-relaxed font-medium">
                {s.desc}
              </p>
            </div>
          ))}
        </div>

        <div className="flex flex-col items-center gap-4">
          <a
            href={apkUrl}
            download="app-release.apk"
            rel="noopener noreferrer"
            onClick={() => triggerDownloadConfetti()}
            className="neo-btn inline-flex items-center gap-3 px-8 py-4 bg-[#FFE55C] text-[#111111] font-extrabold text-sm sm:text-base"
          >
            <Download className="w-5 h-5" />
            <span className="tabular-nums">
              Download Android APK ({tagName} • {apkSizeMb})
            </span>
          </a>

          <div className="flex items-center gap-2 text-xs font-semibold text-[#4B4B4B] dark:text-[#B8B4A8]">
            <HelpCircle className="w-4 h-4 flex-shrink-0" />
            <span>
              Upgrading from an older version? Your local SQLite data is
              preserved automatically.
            </span>
          </div>
        </div>
      </div>
    </section>
  );
}
