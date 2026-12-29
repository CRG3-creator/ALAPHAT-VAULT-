/* ALAPHAT VAULT advertising renderer
   Direct campaigns are managed in the private admin dashboard.
   Google AdSense only loads after an approved publisher ID and ad-slot ID are saved. */
(async()=>{
 const client='https://cdndbwsbyegkaeqweuvs.supabase.co';
 const key='sb_publishable_Df3ZR0lcLu9OGTMJsiY45g_PT2LWIuO';
 const slots=[...document.querySelectorAll('[data-av-ad-slot]')];
 if(!slots.length)return;
 const safeUrl=value=>{try{const u=new URL(value);return u.protocol==='https:'?u.href:null}catch{return null}};
 try{
  const{createClient}=await import('https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2.89.0/+esm');
  const db=createClient(client,key);
  const{data,error}=await db.from('site_content').select('content_value').eq('content_key','ad_campaigns').maybeSingle();
  if(error)throw error;
  const config=data?.content_value||{};
  const campaigns=Array.isArray(config.campaigns)?config.campaigns.filter(x=>x&&x.active&&x.title&&safeUrl(x.target_url)):[];
  const adsenseClient=/^ca-pub-[0-9]{10,24}$/.test(config.adsense_client||'')?config.adsense_client:'';
  const adsenseSlot=/^[0-9]{8,20}$/.test(String(config.adsense_slot||''))?String(config.adsense_slot):'';
  if(adsenseClient&&adsenseSlot&&!document.querySelector('script[data-av-adsense]')){
   const script=document.createElement('script');script.async=true;script.crossOrigin='anonymous';script.dataset.avAdsense='true';script.src='https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client='+encodeURIComponent(adsenseClient);document.head.append(script);
  }
  slots.forEach((slot,index)=>{
   const placement=slot.dataset.avAdSlot;
   const candidates=campaigns.filter(x=>x.placement==='all'||x.placement===placement);
   if(candidates.length){
    const ad=candidates[index%candidates.length],url=safeUrl(ad.target_url);
    const link=document.createElement('a');link.className='av-direct-ad';link.href=url;link.target='_blank';link.rel='sponsored noopener noreferrer';
    if(ad.image_url&&safeUrl(ad.image_url)){const img=document.createElement('img');img.src=ad.image_url;img.alt='';img.loading='lazy';link.append(img);}
    const copy=document.createElement('span');const title=document.createElement('strong');title.textContent=ad.title;const description=document.createElement('small');description.textContent=(ad.advertiser?ad.advertiser+' · ':'')+(ad.description||'Discover this sponsor');const label=document.createElement('small');label.textContent='Sponsored';copy.append(title,description,label);link.append(copy);slot.append(link);
   }
   if(adsenseClient&&adsenseSlot){
    const label=document.createElement('span');label.className='av-ad-label';label.textContent='Advertisement';slot.append(label);
    const ins=document.createElement('ins');ins.className='adsbygoogle';ins.style.display='block';ins.dataset.adClient=adsenseClient;ins.dataset.adSlot=adsenseSlot;ins.dataset.adFormat='auto';ins.dataset.fullWidthResponsive='true';slot.append(ins);
    try{(window.adsbygoogle=window.adsbygoogle||[]).push({});}catch(e){console.warn('AdSense slot not ready',e);}
   }
   if(!candidates.length&&!adsenseClient){
    const invite=document.createElement('a');invite.className='av-ad-invite';invite.href='advertise.html';invite.innerHTML='<strong>Promote your business here</strong><span>Reach visitors on ALAPHAT VAULT · Advertise with us ↗</span>';slot.append(invite);
   }
  });
 }catch(e){console.warn('Advertising content could not be loaded',e);slots.forEach(slot=>{const a=document.createElement('a');a.className='av-ad-invite';a.href='advertise.html';a.textContent='Advertise with ALAPHAT VAULT ↗';slot.append(a);});}
})();