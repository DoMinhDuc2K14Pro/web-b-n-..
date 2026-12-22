import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const cors={ "Access-Control-Allow-Origin":"*", "Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods":"POST, OPTIONS" };
Deno.serve(async req=>{
 if(req.method==="OPTIONS") return new Response("ok",{headers:cors});
 if(req.method!=="POST") return new Response("Method not allowed",{status:405,headers:cors});
 try{
  const {email,password}=await req.json();
  if(typeof email!=="string"||typeof password!=="string") return new Response(JSON.stringify({error:"Thiếu email hoặc mật khẩu."}),{status:400,headers:{...cors,"Content-Type":"application/json"}});
  const normalized=email.trim().toLowerCase();
  const url=Deno.env.get("SUPABASE_URL")!, anon=Deno.env.get("SUPABASE_ANON_KEY")!, service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const admin=createClient(url,service,{auth:{persistSession:false}});
  const {data:guard}=await admin.from("admin_login_guard").select("*").eq("login_email",normalized).maybeSingle();
  if(guard?.locked_at) return new Response(JSON.stringify({error:"Tài khoản quản trị đã bị khóa do nhập sai quá 3 lần. Cần quản trị hệ thống khôi phục thủ công."}),{status:423,headers:{...cors,"Content-Type":"application/json"}});
  const auth=createClient(url,anon,{auth:{persistSession:false}});
  const {data,error}=await auth.auth.signInWithPassword({email:normalized,password});
  let isAdmin=false;
  if(!error&&data.user){const {data:profile}=await admin.from("profiles").select("role,is_suspended").eq("id",data.user.id).maybeSingle();isAdmin=profile?.role==="admin"&&!profile?.is_suspended;}
  if(error||!isAdmin){
   const next=(guard?.failed_attempts||0)+1;
   await admin.from("admin_login_guard").upsert({login_email:normalized,failed_attempts:next,locked_at:next>=3?new Date().toISOString():null,updated_at:new Date().toISOString()},{onConflict:"login_email"});
   return new Response(JSON.stringify({error:next>=3?"Đã nhập sai 3 lần. Tài khoản quản trị bị khóa và cần khôi phục thủ công.": "Thông tin quản trị không chính xác. Còn "+(3-next)+" lần thử."}),{status:401,headers:{...cors,"Content-Type":"application/json"}});
  }
  await admin.from("admin_login_guard").upsert({login_email:normalized,failed_attempts:0,locked_at:null,updated_at:new Date().toISOString()},{onConflict:"login_email"});
  return new Response(JSON.stringify({session:data.session,user:data.user}),{status:200,headers:{...cors,"Content-Type":"application/json"}});
 }catch(e){return new Response(JSON.stringify({error:"Lỗi máy chủ xác thực."}),{status:500,headers:{...cors,"Content-Type":"application/json"}})}
});