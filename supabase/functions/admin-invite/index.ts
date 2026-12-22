import { createClient } from "npm:@supabase/supabase-js@2";
const cors={ "Access-Control-Allow-Origin":"*", "Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods":"POST, OPTIONS", "Vary":"Origin" };
const json=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
function keys(){
 const url=Deno.env.get("SUPABASE_URL")!;
 const secret=(()=>{try{return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS")??"{}").default}catch{return ""}})()||Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
 if(!url||!secret)throw new Error("Thiếu cấu hình xác thực phía máy chủ.");
 return {url,secret};
}
Deno.serve(async req=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(req.method!=="POST")return json({error:"Method not allowed."},405);
 try{
  const email="phamminhkhang2014@gmail.com";
  const k=keys();
  const admin=createClient(k.url,k.secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:users,error:listError}=await admin.auth.admin.listUsers({page:1,perPage:1000});
  if(listError)throw listError;
  const existing=users.users.find(u=>u.email?.toLowerCase()===email);
  if(existing){
   const {data:profile}=await admin.from("profiles").select("role,is_suspended").eq("id",existing.id).maybeSingle();
   if(existing.email_confirmed_at){
    return json({ok:true,alreadyExists:true,message:"Tài khoản đã được xác minh. Tài khoản này đã có thể đăng nhập Admin."});
   }
   return json({ok:true,pending:true,message:"Lời mời/tài khoản đã được tạo trước đó. Hãy tìm email xác minh mới nhất trong Inbox và Spam. Tài khoản được cấp quyền Admin sau khi xác minh."});
  }
  const {data:claimed,error:claimError}=await admin.rpc("claim_admin_invite_send",{p_email:email});
  if(claimError)throw claimError;
  if(!claimed)return json({error:"Bạn vừa yêu cầu gửi thư. Vui lòng chờ 2 phút trước khi gửi lại."},429);
  const {data,error}=await admin.auth.admin.inviteUserByEmail(email,{
    data:{username:"khang2014",full_name:""},
    redirectTo:"https://dominhduc2k14pro.github.io/web-b-n-../auth.html"
  });
  if(error)throw error;
  return json({ok:true,message:"Đã gửi thư mời quản trị đến phamminhkhang2014@gmail.com. Mở email và bấm xác nhận để kích hoạt tài khoản Admin."});
 }catch(e){
  return json({error:e instanceof Error?e.message:"Không gửi được thư mời. Kiểm tra cấu hình Auth email và Redirect URLs."},500);
 }
});