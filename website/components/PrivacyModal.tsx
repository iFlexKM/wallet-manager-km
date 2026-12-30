"use client";

import { X, ShieldCheck } from "lucide-react";
import { SITE_CONFIG } from "@/lib/config";

interface PrivacyModalProps {
  isOpen: boolean;
  onClose: () => void;
}

export default function PrivacyModal({ isOpen, onClose }: PrivacyModalProps) {
  if (!isOpen) return null;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/60 backdrop-blur-sm">
      <div className="relative w-full max-w-2xl max-h-[85vh] overflow-y-auto rounded-3xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] p-6 sm:p-8 shadow-2xl text-[#111318] dark:text-[#F9FAFB]">
        {/* Header */}
        <div className="flex items-center justify-between pb-4 border-b border-[#E8E6E1] dark:border-[#1F2937] mb-6">
          <div className="flex items-center gap-2.5">
            <div className="w-8 h-8 rounded-xl bg-[#10B981]/10 text-[#10B981] flex items-center justify-center">
              <ShieldCheck className="w-5 h-5" />
            </div>
            <h3 className="text-xl font-bold">Privacy Policy</h3>
          </div>
          <button
            onClick={onClose}
            className="p-2 rounded-xl text-[#6B7280] dark:text-[#9CA3AF] hover:bg-[#F8F7F4] dark:hover:bg-[#1F2937] transition-colors"
            aria-label="Close Privacy Summary"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Content */}
        <div className="space-y-4 text-sm leading-relaxed text-[#6B7280] dark:text-[#9CA3AF]">
          <p className="font-semibold text-[#111318] dark:text-[#F9FAFB]">
            Last Updated: December 2026
          </p>

          <h4 className="text-base font-bold text-[#111318] dark:text-[#F9FAFB] pt-2">
            1. Zero Collection of Personal Financial Data
          </h4>
          <p>
            Wallet Manager does not collect, transmit, sell, or analyze your
            transaction records, bank balances, or receipt photographs.
            Everything is stored locally in a private SQLite database on your
            device.
          </p>

          <h4 className="text-base font-bold text-[#111318] dark:text-[#F9FAFB] pt-2">
            2. Google Drive AppData Synchronization
          </h4>
          <p>
            If you enable Google Drive sync, backups are stored in your hidden
            Google Drive{" "}
            <code className="font-mono text-xs bg-[#F8F7F4] dark:bg-[#090D16] px-1 py-0.5 rounded">
              appDataFolder
            </code>{" "}
            using the restricted{" "}
            <code className="font-mono text-xs bg-[#F8F7F4] dark:bg-[#090D16] px-1 py-0.5 rounded">
              drive.appdata
            </code>{" "}
            scope and cannot be accessed by third parties.
          </p>

          <h4 className="text-base font-bold text-[#111318] dark:text-[#F9FAFB] pt-2">
            3. Permanent Account &amp; Data Deletion
          </h4>
          <p>
            You can permanently delete your Firebase Auth account and wipe all
            local SQLite data, receipts, and preferences anytime from{" "}
            <strong>More / Settings → Delete Account Permanently</strong>, or
            contact us at{" "}
            <a
              href={`mailto:${SITE_CONFIG.supportEmail}`}
              className="text-[#D99B26] hover:underline"
            >
              {SITE_CONFIG.supportEmail}
            </a>
            .
          </p>

          <h4 className="text-base font-bold text-[#111318] dark:text-[#F9FAFB] pt-2">
            4. Open-Source Transparency
          </h4>
          <p>
            Source code is public on GitHub under{" "}
            <code className="font-mono text-xs bg-[#F8F7F4] dark:bg-[#090D16] px-1 py-0.5 rounded">
              {SITE_CONFIG.github.owner}/{SITE_CONFIG.github.repo}
            </code>
            .
          </p>
        </div>

        {/* Footer */}
        <div className="mt-8 pt-4 border-t border-[#E8E6E1] dark:border-[#1F2937] flex justify-end">
          <button
            onClick={onClose}
            className="px-6 py-2.5 rounded-full bg-[#D99B26] hover:bg-[#C4881B] text-white font-bold text-xs transition-all"
          >
            I Understand
          </button>
        </div>
      </div>
    </div>
  );
}
