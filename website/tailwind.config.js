/** @type {import('tailwindcss').Config} */
module.exports = {
  darkMode: 'class',
  content: [
    "./app/**/*.{js,ts,jsx,tsx,mdx}",
    "./pages/**/*.{js,ts,jsx,tsx,mdx}",
    "./components/**/*.{js,ts,jsx,tsx,mdx}",
  ],
  theme: {
    extend: {
      colors: {
        editorial: {
          lightBg: '#F8F7F4',
          lightCard: '#FFFFFF',
          lightBorder: '#E8E6E1',
          lightText: '#111318',
          lightMuted: '#6B7280',
          darkBg: '#090D16',
          darkCard: '#111827',
          darkBorder: '#1F2937',
          darkText: '#F9FAFB',
          darkMuted: '#9CA3AF',
          amber: '#D99B26',
          emerald: '#10B981',
          coral: '#EF4444',
        },
      },
      fontFamily: {
        sans: ['var(--font-sans)', 'system-ui', 'sans-serif'],
        mono: ['var(--font-mono)', 'monospace'],
      },
      boxShadow: {
        'editorial-sm': '0 1px 2px rgba(17, 19, 24, 0.04)',
        'editorial-md': '0 12px 32px -12px rgba(17, 19, 24, 0.12)',
        'glow-amber': '0 10px 28px -6px rgba(217, 155, 38, 0.35)',
        'phone-frame': '0 25px 60px -15px rgba(17, 19, 24, 0.25), 0 0 0 1px rgba(17, 19, 24, 0.08)',
        'phone-dark': '0 25px 60px -15px rgba(0, 0, 0, 0.65), 0 0 0 1px rgba(255, 255, 255, 0.10)',
      },
    },
  },
  plugins: [],
};
