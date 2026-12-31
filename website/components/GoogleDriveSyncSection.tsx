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
      className="relative py-20 lg:py-24 border-t-2 border-[#111111] dark:border-[#F5F2E8]"
    >
      <div className="relative max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-10 items-center">
          {/* Left Explanation */}
          <div className="lg:col-span-6">
            <div className="w-12 h-12 rounded-2xl bg-[#D6C7FF] border-2 border-[#111111] text-[#111111] flex items-center justify-center mb-6 shadow-[2px_2px_0px_#111111]">
              <Cloud className="w-6 h-6" />
            </div>
            <div className="inline-block px-3 py-1 neo-badge bg-[#D6C7FF] text-[#111111] text-xs font-extrabold uppercase tracking-wider mb-3">
              Google Drive AppData Sync
            </div>
            <h2 className="text-3xl sm:text-4xl font-extrabold text-[#111111] dark:text-[#F5F2E8] tracking-tight mb-4">
              Your backups, in your own hidden Drive vault.
            </h2>
            <p className="text-[#4B4B4B] dark:text-[#B8B4A8] text-base leading-relaxed mb-6 font-medium">
              Wallet Manager backs up your SQLite database and receipt photos as
              a{" "}
              <code className="bg-[#FFE55C] text-[#111111] border border-[#111111] px-1.5 py-0.5 rounded font-mono text-xs font-bold">
                .wmbak
              </code>{" "}
              archive inside your personal Google Drive{" "}
              <code className="bg-[#FFE55C] text-[#111111] border border-[#111111] px-1.5 py-0.5 rounded font-mono text-xs font-bold">
                appDataFolder
              </code>{" "}
              over HTTPS—with no intermediary servers. Legacy{" "}
              <code>.sqlite</code> backups still restore.
            </p>

            <div className="space-y-3 text-sm font-bold text-[#111111] dark:text-[#F5F2E8]">
              <div className="flex items-center gap-3">
                <ShieldCheck className="w-5 h-5 text-[#0F7A4D] dark:text-[#69C9A0] flex-shrink-0" />
                <span>Restricted drive.appdata scope only</span>
              </div>
              <div className="flex items-center gap-3">
                <Lock className="w-5 h-5 flex-shrink-0" />
                <span>Schema version checks &amp; rollback on restore</span>
              </div>
              <div className="flex items-center gap-3">
                <Database className="w-5 h-5 text-[#0F7A4D] dark:text-[#69C9A0] flex-shrink-0" />
                <span>Plus Monthly PDF summary &amp; CSV import/export</span>
              </div>
            </div>
          </div>

          {/* Right Architecture Flow Card */}
          <div className="lg:col-span-6">
            <div className="neo-card p-6 sm:p-8 bg-white dark:bg-[#1F1F1F]">
              <div className="flex flex-col sm:flex-row items-center justify-between gap-4 text-[#111111]">
                <div className="flex-1 w-full p-4 rounded-2xl bg-[#FFE55C] border-2 border-[#111111] text-center">
                  <Smartphone className="w-7 h-7 mx-auto mb-2" />
                  <div className="text-sm font-extrabold">Local SQLite</div>
                  <div className="text-xs font-semibold opacity-80 mt-1">
                    On-device ledger
                  </div>
                </div>

                <ArrowRight className="w-5 h-5 text-[#111111] dark:text-[#F5F2E8] rotate-90 sm:rotate-0 flex-shrink-0" />

                <div className="flex-1 w-full p-4 rounded-2xl bg-[#D6C7FF] border-2 border-[#111111] text-center">
                  <Lock className="w-7 h-7 mx-auto mb-2" />
                  <div className="text-sm font-extrabold">HTTPS Transit</div>
                  <div className="text-xs font-semibold opacity-80 mt-1">
                    Direct OAuth 2.0
                  </div>
                </div>

                <ArrowRight className="w-5 h-5 text-[#111111] dark:text-[#F5F2E8] rotate-90 sm:rotate-0 flex-shrink-0" />

                <div className="flex-1 w-full p-4 rounded-2xl bg-[#B8E8D2] border-2 border-[#111111] text-center">
                  <Cloud className="w-7 h-7 mx-auto mb-2" />
                  <div className="text-sm font-extrabold">AppData Vault</div>
                  <div className="text-xs font-semibold opacity-80 mt-1">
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
