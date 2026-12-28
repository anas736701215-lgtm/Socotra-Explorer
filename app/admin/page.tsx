import Link from 'next/link';import {createServerSupabase} from '@/lib/supabase-server';import {redirect} from 'next/navigation';
export default async function Admin(){
 let user=null;let role:string|null=null;
 try{const supabase=await createServerSupabase();const {data:{user:u}}=await supabase.auth.getUser();user=u;if(user){const {data}=await supabase.from('profiles').select('role').eq('id',user.id).maybeSingle();role=data?.role??null}}catch{}
 if(!user)return <main className="shell"><section className="section"><h1>دخول الإدارة</h1><p className="muted">اربط مشروع Supabase وأنشئ حساب مدير ثم عيّن له دور admin من قاعدة البيانات.</p><p className="notice">لم يتم إعداد بيانات الاتصال بعد أو لم يتم تسجيل الدخول. راجع ملف README وإعدادات البيئة.</p><Link className="btn" href="/">العودة للموقع</Link></section></main>;
 if(!['admin','editor','operator'].includes(role||''))redirect('/');
 return <main className="shell"><section className="section"><h1>لوحة الإدارة</h1><p>مرحباً {user.email}</p><div className="adminGrid"><aside className="panel"><b>القائمة الإدارية</b><p className="muted">نظرة عامة</p><p className="muted">الوجهات</p><p className="muted">الشركات والباقات</p><p className="muted">طلبات الحجز</p><p className="muted">مراجعة العروض</p></aside><div className="panel"><h2>تم التحقق من جلسة الدخول</h2><p className="muted">الدور الحالي: {role}. هذه نقطة انطلاق محمية؛ أضف شاشات CRUD ومراجعة البيانات حسب سير العمل قبل الإطلاق.</p></div></div></section></main>
}
