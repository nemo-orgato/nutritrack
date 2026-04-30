import type { CapacitorConfig } from '@capacitor/cli';

/**
 * iOS shell loads the deployed site so web and app stay in sync.
 * After `npm run build`, run: npx cap sync ios && npx cap open ios`
 */
const config: CapacitorConfig = {
  appId: 'org.orgato.nemo',
  appName: 'NutriTrack',
  webDir: 'dist',
  server: {
    url: 'https://nutritrack-lx8aj1wte-kaarhsg-cpus-projects.vercel.app',
    cleartext: false,
  },
};

export default config;
