import { z } from 'zod';
import type { EmailVerificationDelivery } from '../auth.js';

export function verificationDeliveryFromEnvironment(env: NodeJS.ProcessEnv): EmailVerificationDelivery | undefined {
  if (env.EMAIL_VERIFICATION_ENABLED !== 'true') return undefined;
  const required = z.string().trim().min(1);
  const config = {
    service_id: required.parse(env.EMAILJS_SERVICE_ID),
    template_id: required.parse(env.EMAILJS_VERIFICATION_TEMPLATE_ID),
    user_id: required.parse(env.EMAILJS_PUBLIC_KEY),
    accessToken: required.parse(env.EMAILJS_PRIVATE_KEY),
  };
  if (config.template_id === env.EMAILJS_TEMPLATE_ID?.trim())
    throw new Error('Email verification requires a separate EmailJS template');
  return {
    async sendEmailVerification({ email, token, expiresAt }) {
      const response = await fetch('https://api.emailjs.com/api/v1.0/email/send', {
        method: 'POST', redirect: 'error', signal: AbortSignal.timeout(10000),
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ ...config, template_params: {
          to_email: email, verification_code: token, expires_at: expiresAt.toISOString(),
        } }),
      });
      if (!response.ok) throw new Error('EmailJS email verification delivery failed');
    },
  };
}
