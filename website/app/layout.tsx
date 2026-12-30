import type { Metadata, Viewport } from "next";
import { Space_Grotesk, JetBrains_Mono } from "next/font/google";
import { GitHubReleaseProvider } from "@/hooks/useGitHubRelease";
import { ThemeProvider } from "@/hooks/useTheme";
import "./globals.css";

const spaceGrotesk = Space_Grotesk({
  subsets: ["latin"],
  display: "swap",
  variable: "--font-sans",
});

const jetbrainsMono = JetBrains_Mono({
  subsets: ["latin"],
  display: "swap",
  variable: "--font-mono",
});

export const viewport: Viewport = {
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#FFFDF4" },
    { media: "(prefers-color-scheme: dark)", color: "#141414" },
  ],
  width: "device-width",
  initialScale: 1,
};

export const metadata: Metadata = {
  metadataBase: new URL("https://walletmanager.pages.dev"),
  title: "Wallet Manager — Offline-First Personal Finance & Expense Tracker",
  description:
    "Pastel-Bento personal finance app for Android. Offline SQLite ledger, Total Balance & 2x2 Bento Dashboard, Recurring reminders, Savings Goals, Udhaar tracker, Receipts, Monthly PDF export, and Google Drive AppData sync.",
  keywords: [
    "Wallet Manager",
    "Money Manager",
    "Expense Tracker",
    "Personal Finance",
    "Offline Budget App",
    "Udhaar Tracker",
    "Android APK Download",
    "Google Drive Sync Expense",
  ],
  authors: [{ name: "Kamlesh Mali" }],
  alternates: {
    canonical: "/",
  },
  openGraph: {
    title: "Wallet Manager — Pastel-Bento Personal Finance for Android",
    description:
      "Offline-first, 100% private expense tracker with Pastel-Bento dashboard, Recurring reminders, Savings Goals, Udhaar tracker, PDF export, and Google Drive AppData sync.",
    type: "website",
    url: "https://walletmanager.pages.dev",
    siteName: "Wallet Manager",
    images: [
      {
        url: "/og-image.png",
        width: 1200,
        height: 630,
        alt: "Wallet Manager — Offline-First Personal Finance & Expense Tracker",
      },
    ],
  },
  twitter: {
    card: "summary_large_image",
    title: "Wallet Manager — Offline-First Expense Tracker",
    description:
      "Manage cashflow, goals, udhaar, receipts, and Google Drive AppData sync with zero telemetry.",
    images: ["/og-image.png"],
  },
  icons: {
    icon: [
      { url: "/favicon.ico" },
      { url: "/favicon-16x16.png", sizes: "16x16", type: "image/png" },
      { url: "/favicon-32x32.png", sizes: "32x32", type: "image/png" },
      { url: "/android-chrome-192x192.png", sizes: "192x192", type: "image/png" },
      { url: "/android-chrome-512x512.png", sizes: "512x512", type: "image/png" },
    ],
    apple: [
      { url: "/apple-touch-icon.png", sizes: "180x180", type: "image/png" },
    ],
  },
  manifest: "/site.webmanifest",
};

const themeInitScript = `
(function(){
  try {
    var t = localStorage.getItem('wallet_manager_theme_v1') || 'system';
    var d = t === 'dark' || (t === 'system' && window.matchMedia('(prefers-color-scheme: dark)').matches);
    if (d) { document.documentElement.classList.add('dark'); document.documentElement.style.colorScheme = 'dark'; }
    else { document.documentElement.classList.remove('dark'); document.documentElement.style.colorScheme = 'light'; }
  } catch (e) {}
})();
`;

export default function RootLayout({
  children,
}: {
  children: React.ReactNode;
}) {
  return (
    <html
      lang="en"
      className={`scroll-smooth ${spaceGrotesk.variable} ${jetbrainsMono.variable}`}
      suppressHydrationWarning
    >
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeInitScript }} />
      </head>
      <body className="min-h-screen paper-dot-bg text-[#111111] dark:text-[#F5F2E8] font-sans antialiased selection:bg-[#FFE55C] selection:text-[#111111]">
        <ThemeProvider>
          <GitHubReleaseProvider>{children}</GitHubReleaseProvider>
        </ThemeProvider>
      </body>
    </html>
  );
}
