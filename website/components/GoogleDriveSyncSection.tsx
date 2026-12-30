import {
  Cloud,
  Database,
  ShieldCheck,
  Smartphone,
  ArrowRight,
  Lock,
} from "lucide-react";

export default function GoogleDriveSyncSection() {
  return (
    <section
      id="sync"
      className="relative py-20 lg:py-28 bg-[#F8F7F4] dark:bg-[#090D16] border-t border-[#E8E6E1] dark:border-[#1F2937] transition-colors duration-200"
    >
      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-10 items-center">
          {/* Left Explanation */}
          <div className="lg:col-span-6">
            <div className="w-12 h-12 rounded-2xl bg-[#D99B26]/10 border border-[#D99B26]/25 text-[#D99B26] flex items-center justify-center mb-6">
              <Cloud className="w-6 h-6" />
            </div>
            <div className="text-xs font-bold uppercase tracking-wider text-[#D99B26] mb-2">
              Google Drive AppData Sync
            </div>
            <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111318] dark:text-[#F9FAFB] tracking-tight mb-4">
              Your backups, in your own hidden Drive vault.
            </h2>
            <p className="text-[#6B7280] dark:text-[#9CA3AF] text-base leading-relaxed mb-6">
              Wallet Manager stores your SQLite backup directly inside your
              personal Google Drive{" "}
              <code className="text-[#D99B26] bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] px-1.5 py-0.5 rounded font-mono text-xs">
                appDataFolder
              </code>{" "}
              over encrypted HTTPS—completely isolated from other apps and
              without any intermediary servers.
            </p>

            <div className="space-y-3">
              <div className="flex items-center gap-3 text-sm font-semibold text-[#111318] dark:text-[#F9FAFB]">
                <ShieldCheck className="w-5 h-5 text-[#10B981] flex-shrink-0" />
                <span>
                  Restricted{" "}
                  <code className="text-[#D99B26] font-mono text-xs">
                    drive.appdata
                  </code>{" "}
                  scope only
                </span>
              </div>
              <div className="flex items-center gap-3 text-sm font-semibold text-[#111318] dark:text-[#F9FAFB]">
                <Lock className="w-5 h-5 text-[#D99B26] flex-shrink-0" />
                <span>Atomic SQLite verification &amp; rollback on restore</span>
              </div>
              <div className="flex items-center gap-3 text-sm font-semibold text-[#111318] dark:text-[#F9FAFB]">
                <Database className="w-5 h-5 text-[#10B981] flex-shrink-0" />
                <span>Plus Monthly PDF summary &amp; CSV import/export</span>
              </div>
            </div>
          </div>

          {/* Right Architecture Flow Card */}
          <div className="lg:col-span-6">
            <div className="p-6 sm:p-8 rounded-3xl bg-white dark:bg-[#111827] border border-[#E8E6E1] dark:border-[#1F2937] shadow-editorial-md">
              <div className="flex flex-col sm:flex-row items-center justify-between gap-4">
                <div className="flex-1 w-full p-4 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-center">
                  <Smartphone className="w-7 h-7 text-[#D99B26] mx-auto mb-2" />
                  <div className="text-sm font-bold text-[#111318] dark:text-[#F9FAFB]">
                    Local SQLite
                  </div>
                  <div className="text-xs text-[#6B7280] dark:text-[#9CA3AF] mt-1">
                    On-device ledger
                  </div>
                </div>

                <ArrowRight className="w-5 h-5 text-[#D99B26] rotate-90 sm:rotate-0 flex-shrink-0" />

                <div className="flex-1 w-full p-4 rounded-2xl bg-[#D99B26]/10 border border-[#D99B26]/25 text-center">
                  <Lock className="w-7 h-7 text-[#D99B26] mx-auto mb-2" />
                  <div className="text-sm font-bold text-[#111318] dark:text-[#F9FAFB]">
                    HTTPS Transit
                  </div>
                  <div className="text-xs text-[#6B7280] dark:text-[#9CA3AF] mt-1">
                    Direct OAuth 2.0
                  </div>
                </div>

                <ArrowRight className="w-5 h-5 text-[#D99B26] rotate-90 sm:rotate-0 flex-shrink-0" />

                <div className="flex-1 w-full p-4 rounded-2xl bg-[#F8F7F4] dark:bg-[#090D16] border border-[#E8E6E1] dark:border-[#1F2937] text-center">
                  <Cloud className="w-7 h-7 text-[#10B981] mx-auto mb-2" />
                  <div className="text-sm font-bold text-[#111318] dark:text-[#F9FAFB]">
                    AppData Vault
                  </div>
                  <div className="text-xs text-[#6B7280] dark:text-[#9CA3AF] mt-1">
                    Hidden Drive space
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
