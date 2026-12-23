# Khotwa web • 2026-12-23

Use khotwa-site as the Next.js project root. Run npm ci, npm run build, npm run typecheck and node scripts/smoke-api.mjs. Run npm start for local port 3000. Workspaces are served from /workspace/students under the same origin. Leave NEXT_PUBLIC_DASHBOARD_URL unset.

The signed-in view is read-only. Use synthetic accounts and records only. No institution or team changes. Existing staging accounts can sign in. Leave KHOTWA_REGISTRATION_MODE unset until the API requires email verification and supports the mobile flow. The BFF uses VERCEL_PROJECT_PRODUCTION_URL or VERCEL_URL. For custom domains use an explicit KHOTWA_WEB_ORIGINS allowlist of exact origins.

The integrated dashboard is built from the sibling Khotwa-wep repository (c5dfa64). Run npm run build and npm run lint there, then node scripts/dashboard.mjs here before updating the deployment. Only the selected browser assets are shipped. Front-end tests used synthetic sessions and checked account redirects, navigation, filtering and sign-out on 320, 390 and 1440px. No real user or email tests.
