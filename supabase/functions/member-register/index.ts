import { createClient } from "npm:@supabase/supabase-js@2";
const cors = {"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
const out = (body: unknown, status=200) => new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
function serviceKey(){
  let secret="";
  try{secret=JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS")??"{}").default??""}catch{}
  return secret || Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
}
Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok",{headers:cors});
  if (req.method !== "POST") return out({error:"Method not allowed."},405);
  try {
    const b = await req.json();
    const username = typeof b.username==="string" ? b.username.trim().toLowerCase() : "";
    const full_name = typeof b.full_name==="string" ? b.full_name.replace(/[\u0000-\u001f\u007f]/g,"").trim().slice(0,80) : "";
    const password = typeof b.password==="string" ? b.password : "";
    if (!/^[a-z0-9_]{3,24}$/.test(username)) return out({error:"Tên đăng nhập cần 3–24 ký tự a-z, số hoặc _."},400);
    if (["admin","administrator","support","root","system","owner"].includes(username)) return out({error:"Tên đăng nhập này không được phép sử dụng."},400);
    if (!full_name) return out({error:"Nhập họ và tên."},400);
    if (password.length<8 || password.length>72) return out({error:"Mật khẩu cần từ 8 đến 72 ký tự."},400);
    const url=Deno.env.get("SUPABASE_URL") ?? "";
    const key=serviceKey();
    if(!url || !key) throw new Error("Thiếu cấu hình máy chủ.");
    const admin=createClient(url,key,{auth:{persistSession:false,autoRefreshToken:false}});
    const ip=req.headers.get("cf-connecting-ip") || req.headers.get("x-real-ip") || req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() || "unknown";
    const raw=await crypto.subtle.digest("SHA-256",new TextEncoder().encode(key+":"+ip));
    const hash=Array.from(new Uint8Array(raw),v=>v.toString(16).padStart(2,"0")).join("");
    const {data:allowed,error:limitError}=await admin.rpc("consume_member_registration_attempt",{p_ip_hash:hash});
    if(limitError) throw limitError;
    if(allowed!==true) return out({error:"Đăng ký quá nhiều lần từ mạng này. Thử lại sau khoảng 1 giờ."},429);
    const {data:existing,error:lookupError}=await admin.from("profiles").select("id").eq("username",username).maybeSingle();
    if(lookupError) throw lookupError;
    if(existing) return out({error:"Tên đăng nhập đã được sử dụng."},409);
    const email=username+"@members.haitacstore7s.invalid";
    const {data,error}=await admin.auth.admin.createUser({email,password,email_confirm:true,user_metadata:{username,full_name}});
    if(error) return out({error:error.message.toLowerCase().includes("duplicate")?"Tên đăng nhập đã được sử dụng.":"Không tạo được tài khoản. Hãy thử tên đăng nhập khác."},409);
    if(!data.user) throw new Error("Không tạo được tài khoản.");
    return out({ok:true,username});
  } catch (e) {
    console.error("member-register:",e instanceof Error?e.message:"unknown");
    return out({error:"Máy chủ chưa tạo được tài khoản. Vui lòng thử lại."},500);
  }
});