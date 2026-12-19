import { randomBytes, randomUUID } from 'node:crypto';
import { PrismaClient } from '@prisma/client';
import { LoginTicket } from 'google-auth-library';
import { afterEach, expect, it, vi } from 'vitest';
import { buildApp } from '../src/app.js';
import { resetDeliveryFromEnvironment } from '../src/mail/reset-delivery.js';

const verify = vi.hoisted(() => vi.fn());
vi.mock('google-auth-library', async importOriginal => ({
  ...await importOriginal<typeof import('google-auth-library')>(),
  OAuth2Client: class { verifyIdToken = verify; },
}));
afterEach(() => { vi.restoreAllMocks(); vi.unstubAllEnvs(); });
it('requires proof before linking and preserves the original owner on repeat login', async () => {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) throw Error('TEST_DATABASE_URL required');
  const prisma = new PrismaClient({datasources:{db:{url}}});
  const app = await buildApp({prisma, storageKey:randomBytes(32)});
  const email = randomUUID()+'@example.test';
  const password = randomUUID();
  const idToken = 'synthetic';
  vi.stubEnv('GOOGLE_WEB_CLIENT_ID','test-audience');
  verify.mockRejectedValueOnce(Error());
  const submit = (secret?:string) => app.inject({method:'POST',url:'/v1/auth/google',payload:{idToken,password:secret}});
  try {
    expect((await submit()).statusCode).toBe(401);
    expect(verify).toHaveBeenCalledWith({idToken,audience:'test-audience'});
    const ticket = new LoginTicket(undefined,{iss:'https://accounts.google.com',sub:randomUUID(),aud:'test-audience',iat:1,exp:2,email,email_verified:true});
    verify.mockResolvedValue(ticket);
    expect((await submit()).json().error.code).toBe('GOOGLE_CREATE');
    const owner = (await app.inject({method:'POST',url:'/v1/auth/register',payload:{email,password}})).json().user.id;
    expect((await submit()).json().error.code).toBe('GOOGLE_LINK');
    expect((await submit(randomUUID())).statusCode).toBe(401);
    expect((await submit(password)).json().user.id).toBe(owner);
    expect((await submit()).json().user.id).toBe(owner);
  } finally {
    await app.close();
    await prisma.user.deleteMany({where:{email}});
    await prisma.$disconnect();
  }
});

it('allows a pending password signup to link verified Google only after its existing password is confirmed', async () => {
  const url = process.env.TEST_DATABASE_URL;
  if (!url) throw Error('TEST_DATABASE_URL required');
  const prisma = new PrismaClient({ datasources: { db: { url } } });
  const app = await buildApp({ prisma, storageKey: randomBytes(32), verificationDelivery: {
    async sendEmailVerification() {},
  } });
  const email = randomUUID() + '@example.test';
  const password = randomUUID();
  const idToken = 'synthetic';
  vi.stubEnv('GOOGLE_WEB_CLIENT_ID', 'test-audience');
  verify.mockResolvedValue(new LoginTicket(undefined, {
    iss: 'https://accounts.google.com', sub: randomUUID(), aud: 'test-audience',
    iat: 1, exp: 2, email, email_verified: true,
  }));
  const submit = (secret?: string) => app.inject({
    method: 'POST', url: '/v1/auth/google', payload: { idToken, password: secret },
  });
  try {
    expect((await app.inject({ method: 'POST', url: '/v1/auth/register', payload: { email, password } })).statusCode).toBe(202);
    const pending = await prisma.user.findUniqueOrThrow({ where: { email } });
    expect(pending.emailVerificationPending).toBe(true);
    expect((await submit()).json().error.code).toBe('GOOGLE_LINK');
    expect((await submit(password)).json().user.id).toBe(pending.id);
    const linked = await prisma.user.findUniqueOrThrow({ where: { email } });
    expect(linked.emailVerificationPending).toBe(false);
    expect(linked.emailVerifiedAt).toBeInstanceOf(Date);
    expect(linked.emailVerificationTokenHash).toBeNull();
  } finally {
    await app.close();
    await prisma.user.deleteMany({ where: { email } });
    await prisma.$disconnect();
  }
});

it('uses only recovery fields in EmailJS and reports transport failures', async () => {
  const mail = resetDeliveryFromEnvironment({EMAILJS_ENABLED:'true',EMAILJS_PUBLIC_KEY:'pub',
    EMAILJS_PRIVATE_KEY:'private',EMAILJS_TEMPLATE_ID:'reset',EMAILJS_SERVICE_ID:'test'});
  const send = vi.spyOn(globalThis,'fetch').mockResolvedValueOnce(new Response('OK')).mockResolvedValueOnce(new Response('',{status:429}));
  const message = {email:'demo@example.test',token:'x'.repeat(43),expiresAt:new Date()};
  await mail!.sendPasswordReset(message);
  expect(JSON.parse(String(send.mock.calls[0]?.[1]?.body)).template_params).toEqual({
    to_email:message.email,reset_code:message.token,expires_at:message.expiresAt.toISOString(),
  });
  await expect(mail!.sendPasswordReset(message)).rejects.toThrow('EmailJS delivery failed');
});
