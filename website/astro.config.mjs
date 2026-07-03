// @ts-check
import { defineConfig } from 'astro/config';
import tailwindcss from '@tailwindcss/vite';
import sitemap from '@astrojs/sitemap';

// https://astro.build/config
export default defineConfig({
  site: 'https://wopener.dev',
  integrations: [
    sitemap({
      // The post-download redirect page is not useful in search results.
      filter: (page) => !page.includes('/download/thanks'),
    }),
  ],
  vite: {
    plugins: [tailwindcss()],
  },
});
