import { createClient } from "npm:@supabase/supabase-js@2";
const cors={ "Access-Control-Allow-Origin":"*", "Access-Control-Allow-Headers":"authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods":"POST, OPTIONS", "Vary":"Origin" };
const json=(body:unknown,status=200)=>new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
function keys(){
 const url=Deno.env.get("SUPABASE_URL")!;
 const publishable=(()=>{try{return JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS")??"{}").default}catch{return ""}})()||Deno.env.get("SUPABASE_ANON_KEY")!;
 const secret=(()=>{try{return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS")??"{}").default}catch{return ""}})()||Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
 if(!url||!publishable||!secret)throw new Error("Thiếu cấu hình Supabase phía máy chủ.");
 return {url,publishable,secret};
}
Deno.serve(async req=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors});
 if(req.method!=="POST")return json({error:"Method not allowed."},405);
 try{
  const {identifier,password}=await req.json();
  if(typeof identifier!=="string"||typeof password!=="string"||!identifier.trim()||!password)return json({error:"Nhập email/tên đăng nhập và mật khẩu."},400);
  const loginId=identifier.trim().toLowerCase().slice(0,254),k=keys();
  const admin=createClient(k.url,k.secret,{auth:{persistSession:false,autoRefreshToken:false}});
  let profile:any=null;
  let authUser:any=null;
  if(loginId.includes("@")){
   const {data,error}=await admin.auth.admin.listUsers({page:1,perPage:1000});
   if(error)throw error;
   authUser=data.users.find(u=>u.email?.toLowerCase()===loginId)??null;
   if(authUser){
    const q=await admin.from("profiles").select("id,role,is_suspended").eq("id",authUser.id).maybeSingle();
    if(q.error)throw q.error;profile=q.data;
   }
  }else{
   const q=await admin.from("profiles").select("id,role,is_suspended").eq("username",loginId).maybeSingle();
   if(q.error)throw q.error;profile=q.data;
   if(profile){
    const u=await admin.auth.admin.getUserById(profile.id);
    if(u.error)throw u.error;authUser=u.data.user;
   }
  }
  if(!authUser||!profile)return json({error:"Không tìm thấy tài khoản. Kiểm tra lại email/tên đăng nhập hoặc đăng ký tài khoản mới."},404);
  if(profile.is_suspended)return json({error:"Tài khoản đã bị khóa. Hãy liên hệ quản trị viên."},403);
  if(profile.role==="admin")return json({error:"Đây là tài khoản quản trị. Hãy đăng nhập tại trang Quản trị viên."},403);
  if(!authUser.email_confirmed_at)return json({error:"Tài khoản đã được tạo nhưng email chưa xác minh. Hãy mở Gmail, kiểm tra cả Spam và bấm liên kết xác minh trước khi đăng nhập."},403);
  const auth=createClient(k.url,k.publishable,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data,error}=await auth.auth.signInWithPassword({email:authUser.email!,password});
  if(error||!data.user)return json({error:"Mật khẩu không đúng. Hãy kiểm tra Caps Lock hoặc dùng chức năng Quên mật khẩu."},401);
  return json({session:data.session,user:data.user});
 }catch(e){return json({error:e instanceof Error?e.message:"Lỗi máy chủ đăng nhập."},500)}
});