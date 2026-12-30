import Navbar from "@/components/Navbar";
import Hero from "@/components/Hero";
import FeatureGrid from "@/components/FeatureGrid";
import InteractiveShowcase from "@/components/InteractiveShowcase";
import GoogleDriveSyncSection from "@/components/GoogleDriveSyncSection";
import SecuritySection from "@/components/SecuritySection";
import InstallationGuide from "@/components/InstallationGuide";
import FaqSection from "@/components/FaqSection";
import Footer from "@/components/Footer";
import MobileStickyDownload from "@/components/MobileStickyDownload";

export default function Home() {
  return (
    <div className="flex min-h-screen flex-col paper-dot-bg text-[#111111] dark:text-[#F5F2E8]">
      <Navbar />

      <main className="flex-1">
        <Hero />
        <FeatureGrid />
        <InteractiveShowcase />
        <GoogleDriveSyncSection />
        <SecuritySection />
        <InstallationGuide />
        <FaqSection />
      </main>

      <Footer />
      <MobileStickyDownload />
    </div>
  );
}
