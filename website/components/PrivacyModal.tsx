"use client";

import Link from "next/link";
import { X, ShieldCheck } from "lucide-react";
import { SITE_CONFIG } from "@/lib/config";

interface PrivacyModalProps {
  isOpen: boolean;
  onClose: () => void;
}

export default function PrivacyModal({ isOpen, onClose }: PrivacyModalProps) {
  if (!isOpen) return null;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/50">
      <div className="relative w-full max-w-2xl max-h-[85vh] overflow-y-auto rounded-2xl bg-white dark:bg-[#171C19] border border-[#E4E8E5] dark:border-[#27302B] p-6 sm:p-8 text-[#16201C] dark:text-[#EDF2EF]">
        <div className="flex items-center justify-between pb-4 border-b border-[#E4E8E5] dark:border-[#27302B] mb-6">
          <div className="flex items-center gap-2.5">
            <div className="w-8 h-8 rounded-lg bg-[#E8F1EE] dark:bg-[#1B2B25] text-[#175E4C] dark:text-[#6FC2A8] flex items-center justify-center">
              <ShieldCheck className="w-4 h-4" />
            </div>
            <h3 className="text-xl font-semibold">Privacy summary</h3>
          </div>
          <button
            onClick={onClose}
            className="p-2 rounded-lg text-[#5F6B65] dark:text-[#9DABA3] hover:bg-[#F7F8F7] dark:hover:bg-[#1F2622] transition-colors"
            aria-label="Close privacy summary"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        <div className="space-y-4 text-sm leading-relaxed text-[#5F6B65] dark:text-[#9DABA3]">
          <p className="font-medium text-[#16201C] dark:text-[#EDF2EF]">
            Last updated: December 31, 2026
          </p>

          <h4 className="text-[15px] font-semibold text-[#16201C] dark:text-[#EDF2EF] pt-1">
            1. Local SQLite &amp; receipts
          </h4>
          <p>
            Accounts, transactions, budgets, goals, udhaar entries, and receipt
            photos are stored locally inside Android&apos;s private app storage.
            There are no ads, SMS permissions, or in-app analytics SDKs.
          </p>

          <h4 className="text-[15px] font-semibold text-[#16201C] dark:text-[#EDF2EF] pt-1">
            2. Optional Firebase Auth
          </h4>
          <p>
            Signing in is optional. If you sign in with email or Google,
            Firebase Authentication processes your email address and display
            name. Your financial records are not sent to Firebase.
          </p>

          <h4 className="text-[15px] font-semibold text-[#16201C] dark:text-[#EDF2EF] pt-1">
            3. Optional Google Drive &amp; Android system backup
          </h4>
          <p>
            Drive backups are manual uploads to your hidden{" "}
            <code>appDataFolder</code> (<code>money_manager_backup.wmbak</code>{" "}
            including receipts, sent over HTTPS). Android system backup (
            <code>allowBackup</code> default) may also include local app data
            according to your device settings.
          </p>

          <h4 className="text-[15px] font-semibold text-[#16201C] dark:text-[#EDF2EF] pt-1">
            4. How to delete your data
          </h4>
          <p>
            Go to <strong>More → Delete account permanently</strong>, choose
            whether to also remove your Google Drive backup, and type{" "}
            <code>DELETE</code>. Scheduled reminders, local data, receipts, and
            your Firebase account (if signed in) are deleted. Questions:{" "}
            <a
              href={`mailto:${SITE_CONFIG.supportEmail}`}
              className="text-[#175E4C] dark:text-[#6FC2A8] hover:underline"
            >
              {SITE_CONFIG.supportEmail}
            </a>
            .
          </p>
        </div>

        <div className="mt-8 pt-4 border-t border-[#E4E8E5] dark:border-[#27302B] flex items-center justify-between gap-4">
          <Link
            href="/privacy"
            onClick={onClose}
            className="text-sm font-medium text-[#175E4C] dark:text-[#6FC2A8] hover:underline"
          >
            Read full privacy policy
          </Link>
          <button
            onClick={onClose}
            className="px-5 py-2.5 rounded-xl bg-[#175E4C] dark:bg-[#6FC2A8] text-white dark:text-[#08231B] font-medium text-sm"
          >
            Close
          </button>
        </div>
      </div>
    </div>
  );
}
