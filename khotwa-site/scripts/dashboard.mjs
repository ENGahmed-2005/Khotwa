import {copyFile, cp, mkdir, readFile, writeFile} from 'node:fs/promises';
const dist = '../Khotwa-wep/dist/';
const html = await readFile(dist+'index.html','utf8');
for (const folder of ['assets','fonts','images/logo']) await mkdir('public/'+folder,{recursive:true});
await cp(dist+'assets','public/assets',{recursive:true});
for(const name of ['fonts/NotoSansArabic-Variable.ttf','images/logo/khotwa-app-logo.png'])
  await copyFile(dist+name,'public/'+name);
await writeFile('public/dashboard.html',html.replace('<head>', '<head><title>خطوة | مساحة المتابعة</title><meta name="robots" content="noindex">'));
