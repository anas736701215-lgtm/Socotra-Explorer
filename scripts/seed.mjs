import { createClient } from '@supabase/supabase-js';
import fs from 'node:fs';
import path from 'node:path';

const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
const serviceKey = process.env.SUPABASE_SERVICE_ROLE_KEY;
if (!url || !serviceKey) throw new Error('Set NEXT_PUBLIC_SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY in your local environment. Never expose the service role key in browser code.');
const supabase = createClient(url, serviceKey, { auth: { persistSession: false } });
const data = JSON.parse(fs.readFileSync(path.resolve('public/data/source-data.json'), 'utf8'));
const slugify = (s) => String(s).toLowerCase().normalize('NFKD').replace(/[\u0300-\u036f]/g,'').replace(/[^a-z0-9\u0600-\u06ff]+/g,'-').replace(/^-|-$/g,'') || `place-${Date.now()}`;

for (const d of data.destinations) {
  const name = d['الموقع بالعربية'];
  const row = { slug: slugify(name), name_ar: name, name_en: d['الاسم الإنجليزي'] || null, category: d['التصنيف'] || null, region: d['المنطقة'] || null, description_ar: d['المميزات والأنشطة'] || null, access_safety_notes: d['ملاحظات الوصول والسلامة'] || null, published: false };
  const { error } = await supabase.from('destinations').upsert(row, { onConflict: 'slug' });
  if (error) throw error;
}
for (const c of data.companies) {
  const row = { name: c['الجهة'], website_url: c['رابط الموقع'] || null, notes: c['ملاحظات التحقق'] || null, verification_status: 'unverified' };
  const { error } = await supabase.from('companies').upsert(row, { onConflict: 'name' });
  if (error && !String(error.message).includes('no unique')) throw error;
}
console.log(`Imported ${data.destinations.length} destinations. Company rows were submitted for import; review duplicates before publishing.`);
console.log('Packages are intentionally not auto-published: match each package to its verified company and confirm currency, price date and inclusions first.');
