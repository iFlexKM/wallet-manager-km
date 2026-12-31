import type { Metadata } from "next";
import Link from "next/link";
import {
  ShieldCheck,
  Lock,
  Database,
  Cloud,
  FileCheck,
  ArrowLeft,
  Wallet,
  Smartphone,
  UserCheck,
  Trash2,
} from "lucide-react";
import { SITE_CONFIG } from "@/lib/config";

export const metadata: Metadata = {
  title: "Privacy Policy — Wallet Manager",
  description:
    "Privacy Policy for Wallet Manager covering local SQLite storage, optional Firebase Auth (email, name), Google Drive AppData backup, Android system backup, and data deletion.",
  alternates: {
    canonical: "/privacy",
  },
};

export default function PrivacyPage() {
  return (
    <div className="min-h-screen bg-[#F7F8F7] dark:bg-[#0F1311] text-[#16201C] dark:text-[#EDF2EF] flex flex-col">
      {/* Header Bar */}
      <header className="border-b border-[#E4E8E5] dark:border-[#27302B] bg-white dark:bg-[#171C19] sticky top-0 z-40">
        <div className="max-w-4xl mx-auto px-5 py-4 flex items-center justify-between">
          <Link
            href="/"
            className="flex items-center gap-2.5 focus:outline-none"
            aria-label="Return to Wallet Manager Home"
          >
            <div className="w-8 h-8 rounded-lg bg-[#175E4C] flex items-center justify-center text-white">
              <Wallet className="w-4 h-4" />
            </div>
            <span className="font-semibold text-base tracking-tight">
              Wallet Manager
            </span>
          </Link>
          <Link
            href="/"
            className="inline-flex items-center gap-1.5 text-sm font-medium text-[#175E4C] dark:text-[#6FC2A8] hover:underline"
          >
            <ArrowLeft className="w-4 h-4" />
            <span>Back to home</span>
          </Link>
        </div>
      </header>

      {/* Main Privacy Policy Content */}
      <main className="flex-1 max-w-4xl mx-auto px-5 py-12 sm:py-16">
        <div className="mb-10">
          <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-lg bg-[#E8F1EE] dark:bg-[#1B2B25] text-[#175E4C] dark:text-[#6FC2A8] text-xs font-medium mb-4 border border-[#E4E8E5] dark:border-[#27302B]">
            <ShieldCheck className="w-3.5 h-3.5" />
            Offline-first personal finance
          </div>
          <h1 className="text-3xl sm:text-4xl font-semibold tracking-tight mb-3">
            Privacy policy
          </h1>
          <p className="text-sm text-[#5F6B65] dark:text-[#9DABA3]">
            Last updated: December 31, 2026 · App version {SITE_CONFIG.appVersion}
          </p>
        </div>

        <div className="space-y-8 text-[#5F6B65] dark:text-[#9DABA3] text-[15px] leading-relaxed">
          {/* Summary */}
          <section className="p-6 rounded-2xl bg-white dark:bg-[#171C19] border border-[#E4E8E5] dark:border-[#27302B]">
            <h2 className="text-lg font-semibold text-[#16201C] dark:text-[#EDF2EF] mb-2 flex items-center gap-2">
              <Lock className="w-5 h-5 text-[#175E4C] dark:text-[#6FC2A8]" />
              Summary
            </h2>
            <p className="text-sm">
              Wallet Manager stores your financial ledger (accounts, transactions,
              budgets, recurring bills, savings goals, udhaar entries, and receipt
              photos) locally on your device in SQLite. There are no ads, no SMS
              reading, and no third-party analytics SDKs in the app. Cloud
              features—optional <strong>Firebase Authentication</strong> (email
              and display name) and optional{" "}
              <strong>Google Drive AppData backup</strong>—are only used if you
              choose to sign in or back up.
            </p>
          </section>

          {/* 1. Local On-Device Storage */}
          <section className="space-y-3">
            <h2 className="text-xl font-semibold text-[#16201C] dark:text-[#EDF2EF] flex items-center gap-2">
              <Database className="w-5 h-5 text-[#175E4C] dark:text-[#6FC2A8]" />
              1. Local on-device storage
            </h2>
            <ul className="list-disc list-inside space-y-1.5 text-sm pl-2">
              <li>
                Your accounts, categories, transactions, budgets, recurring
                rules, savings goals, and udhaar entries are saved in a local{" "}
                <code>sqflite</code> SQLite database inside Android&apos;s private
                app storage.
              </li>
              <li>
                Receipt photos you attach are copied into the app&apos;s private{" "}
                <code>receipts/</code> folder and are not placed in your public
                photo gallery.
              </li>
              <li>
                Note: The local SQLite file and receipt files are protected by
                Android&apos;s app sandbox rather than a separate app-level
                database encryption password. If you enable the passcode lock,
                your 4-digit PIN is stored as a salted SHA-256 hash inside{" "}
                <code>flutter_secure_storage</code>, and escalating lockout
                delays survive app restarts.
              </li>
              <li>
                The Android app sets <code>FLAG_SECURE</code> so balances and
                ledger screens are hidden in the Recent Apps switcher and
                screenshots are blocked.
              </li>
            </ul>
          </section>

          {/* 2. Firebase Authentication */}
          <section className="space-y-3">
            <h2 className="text-xl font-semibold text-[#16201C] dark:text-[#EDF2EF] flex items-center gap-2">
              <UserCheck className="w-5 h-5 text-[#175E4C] dark:text-[#6FC2A8]" />
              2. Firebase Authentication (optional)
            </h2>
            <p className="text-sm">
              You can use Wallet Manager completely offline without creating an
              account. If you choose to sign up or sign in using email/password
              or Google Sign-In, authentication is processed by{" "}
              <strong>Google Firebase Authentication</strong>:
            </p>
            <ul className="list-disc list-inside space-y-1.5 text-sm pl-2">
              <li>
                <strong>Data processed:</strong> your email address, display
                name (if provided by you or your Google profile), authentication
                provider ID, and account creation/sign-in timestamps managed by
                Firebase.
              </li>
              <li>
                <strong>What is not sent:</strong> your transactions, account
                balances, budgets, goals, udhaar entries, and receipt photos are{" "}
                <em>never</em> uploaded to Firebase or Firestore.
              </li>
              <li>
                Firebase&apos;s handling of authentication data is governed by
                Google&apos;s Privacy Policy and Firebase Privacy &amp; Security
                terms.
              </li>
            </ul>
          </section>

          {/* 3. Google Drive AppData Backup */}
          <section className="space-y-3">
            <h2 className="text-xl font-semibold text-[#16201C] dark:text-[#EDF2EF] flex items-center gap-2">
              <Cloud className="w-5 h-5 text-[#175E4C] dark:text-[#6FC2A8]" />
              3. Google Drive AppData backup (optional)
            </h2>
            <p className="text-sm">
              If you connect a Google account in{" "}
              <strong>More → Backup and sync</strong>, Wallet Manager can back up
              and restore your data directly to your personal Google Drive:
            </p>
            <ul className="list-disc list-inside space-y-1.5 text-sm pl-2">
              <li>
                The app requests only the restricted{" "}
                <code>https://www.googleapis.com/auth/drive.appdata</code> scope.
              </li>
              <li>
                Backups are stored in your hidden Google Drive{" "}
                <code>appDataFolder</code> as a{" "}
                <code>money_manager_backup.wmbak</code> zip archive containing
                your SQLite database, a schema manifest, and your attached
                receipt photos. Legacy <code>money_manager_backup.sqlite</code>{" "}
                backups remain restorable.
              </li>
              <li>
                Data is sent directly from your device to Google Drive over
                HTTPS and protected at rest by Google Drive&apos;s standard
                server-side encryption. Backups are not separately encrypted
                with a user-supplied passphrase inside the archive.
              </li>
              <li>
                Backups are manual on-demand actions. No intermediary developer
                server receives your Google token or backup files.
              </li>
            </ul>
          </section>

          {/* 4. Android System Backup */}
          <section className="space-y-3">
            <h2 className="text-xl font-semibold text-[#16201C] dark:text-[#EDF2EF] flex items-center gap-2">
              <Smartphone className="w-5 h-5 text-[#175E4C] dark:text-[#6FC2A8]" />
              4. Android system backup
            </h2>
            <p className="text-sm">
              The Android manifest does not explicitly disable{" "}
              <code>android:allowBackup</code>. Therefore, depending on your
              Android version and device settings, Android Auto Backup or
              device-to-device transfer may back up local app files and
              preferences to your personal Google device backup according to
              Android&apos;s system rules. You can disable system backup for
              your device in Android Settings.
            </p>
          </section>

          {/* 5. Android Permissions */}
          <section className="space-y-3">
            <h2 className="text-xl font-semibold text-[#16201C] dark:text-[#EDF2EF]">
              5. Android device permissions
            </h2>
            <ul className="list-disc list-inside space-y-2 text-sm pl-2">
              <li>
                <strong>Camera &amp; photos</strong> (<code>CAMERA</code>,{" "}
                <code>READ_MEDIA_IMAGES</code>,{" "}
                <code>READ/WRITE_EXTERNAL_STORAGE</code> on older Android): used
                only when you attach a receipt photo.
              </li>
              <li>
                <strong>Notifications &amp; boot</strong> (
                <code>POST_NOTIFICATIONS</code>,{" "}
                <code>RECEIVE_BOOT_COMPLETED</code>, <code>VIBRATE</code>): used
                for local daily expense reminders and recurring bill/EMI
                reminders.
              </li>
              <li>
                <strong>Internet</strong> (<code>INTERNET</code>): used for
                optional Firebase Auth, optional Google Drive backup/restore,
                and checking GitHub Releases for app updates.
              </li>
              <li>
                <strong>Install packages</strong> (
                <code>REQUEST_INSTALL_PACKAGES</code>): used only when you tap
                to install an update downloaded from GitHub Releases.
              </li>
              <li>
                <strong>Biometrics</strong> (<code>USE_BIOMETRIC</code>,{" "}
                <code>USE_FINGERPRINT</code>): handled by Android&apos;s system
                biometric prompt. Biometric data is never accessible to the app.
              </li>
            </ul>
            <p className="text-sm">
              Wallet Manager does <strong>not</strong> request SMS (
              <code>READ_SMS</code>, <code>RECEIVE_SMS</code>), Contacts, or
              Location permissions.
            </p>
          </section>

          {/* 6. Deleting Your Data */}
          <section className="space-y-3">
            <h2 className="text-xl font-semibold text-[#16201C] dark:text-[#EDF2EF] flex items-center gap-2">
              <Trash2 className="w-5 h-5 text-[#B5423A] dark:text-[#EF918A]" />
              6. How to delete your account and data
            </h2>
            <ul className="list-disc list-inside space-y-1.5 text-sm pl-2">
              <li>
                Open <strong>More → Delete account permanently</strong>, choose
                whether to <strong>Also delete Google Drive backup</strong>, and
                type <code>DELETE</code> to confirm.
              </li>
              <li>
                This cancels all scheduled notifications, deletes your Firebase
                Auth account (if signed in; re-authentication may be required),
                attempts to remove saved <code>.wmbak</code> and legacy{" "}
                <code>.sqlite</code> backups from Google Drive{" "}
                <code>appDataFolder</code> (and notifies you if removal fails),
                and wipes your local SQLite database, receipt photos, passcode
                hash, and app preferences.
              </li>
              <li>
                You can also manage or remove app data directly in your Google
                Drive settings (<em>Settings → Manage apps → Wallet Manager</em>
                ), or uninstall the app to remove local files on your device.
              </li>
            </ul>
          </section>

          {/* 7. Website & Open Source */}
          <section className="space-y-3">
            <h2 className="text-xl font-semibold text-[#16201C] dark:text-[#EDF2EF] flex items-center gap-2">
              <FileCheck className="w-5 h-5 text-[#175E4C] dark:text-[#6FC2A8]" />
              7. Showcase website &amp; open-source code
            </h2>
            <ul className="list-disc list-inside space-y-1.5 text-sm pl-2">
              <li>
                This website sets zero tracking cookies and uses no third-party
                analytics or advertising scripts. Theme preference is saved only
                in browser <code>localStorage</code>.
              </li>
              <li>
                The hosting provider (Cloudflare Pages) may process standard
                server request logs (such as IP address and timestamp) to serve
                and protect the site.
              </li>
              <li>
                The app checks the public GitHub Releases API for updates.
                Source code is public under the MIT License at{" "}
                <a
                  href={SITE_CONFIG.github.repoUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="text-[#175E4C] dark:text-[#6FC2A8] underline"
                >
                  github.com/{SITE_CONFIG.github.owner}/{SITE_CONFIG.github.repo}
                </a>
                .
              </li>
            </ul>
          </section>

          {/* 8. Contact */}
          <section className="space-y-3">
            <h2 className="text-xl font-semibold text-[#16201C] dark:text-[#EDF2EF]">
              8. Contact
            </h2>
            <p className="text-sm">
              Questions or privacy requests can be emailed to{" "}
              <a
                href={`mailto:${SITE_CONFIG.supportEmail}`}
                className="text-[#175E4C] dark:text-[#6FC2A8] underline"
              >
                {SITE_CONFIG.supportEmail}
              </a>{" "}
              or posted on{" "}
              <a
                href={SITE_CONFIG.github.issuesUrl}
                target="_blank"
                rel="noopener noreferrer"
                className="text-[#175E4C] dark:text-[#6FC2A8] underline"
              >
                GitHub Issues
              </a>
              .
            </p>
          </section>
        </div>
      </main>

      <footer className="border-t border-[#E4E8E5] dark:border-[#27302B] py-8 text-center text-xs text-[#5F6B65] dark:text-[#9DABA3]">
        <div className="max-w-4xl mx-auto px-5 flex flex-col sm:flex-row items-center justify-between gap-4">
          <div>© 2026 Wallet Manager · MIT License</div>
          <div className="flex items-center gap-6">
            <Link href="/" className="hover:underline">
              Home
            </Link>
            <Link href="/terms" className="hover:underline">
              Terms
            </Link>
            <a
              href={SITE_CONFIG.github.repoUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="hover:underline"
            >
              GitHub
            </a>
          </div>
        </div>
      </footer>
    </div>
  );
}
