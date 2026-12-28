'use client';
import Link from 'next/link';
import { useEffect, useState } from 'react';
import { Compass, Moon, Sun } from 'lucide-react';
export function SiteHeader(){
 const [theme,setTheme]=useState<'dark'|'light'>('dark'); const [lang,setLang]=useState<'ar'|'en'>('ar');
 useEffect(()=>{const saved=localStorage.getItem('sx-theme') as 'dark'|'light'|null;if(saved){setTheme(saved);document.documentElement.dataset.theme=saved}},[]);
 function toggleTheme(){const next=theme==='dark'?'light':'dark';setTheme(next);document.documentElement.dataset.theme=next;localStorage.setItem('sx-theme',next)}
 return <header className="topbar"><Link className="brand" href="/"><span className="brandmark"><Compass size={19}/></span><span>سقطرى <small style={{display:'block',fontSize:9,letterSpacing:2,color:'var(--muted)'}}>SOCOTRA EXPLORER</small></span></Link><nav className="nav"><Link href="/">الرئيسية</Link><Link href="/destinations">الوجهات</Link><Link href="/packages">الباقات</Link><Link href="/admin">الإدارة</Link></nav><div className="actions"><button className="btn" onClick={toggleTheme} aria-label="تغيير المظهر">{theme==='dark'?<Sun size={17}/>:<Moon size={17}/>}</button><button className="btn hideMobile" onClick={()=>setLang(lang==='ar'?'en':'ar')}>{lang==='ar'?'EN':'عربي'}</button><Link className="btn primary" href="/packages">اكتشف الرحلات</Link></div></header>
}
