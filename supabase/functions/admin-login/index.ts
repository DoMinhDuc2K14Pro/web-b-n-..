import { createClient } from "npm:@supabase/supabase-js@2";

const origin = "*";
const cors = {
  "Access-Control-Allow-Origin": origin,
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Vary": "Origin",
};
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, "Content-Type": "application/json" } });

function getKeys() {
  const url = Deno.env.get("SUPABASE_URL")!;
  const publishable = (() => {
    try { return JSON.parse(Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") ?? "{}").default; } catch { return ""; }
  })() || Deno.env.get("SUPABASE_ANON_KEY")!;
  const secret = (() => {
    try { return JSON.parse(Deno.env.get("SUPABASE_SECRET_KEYS") ?? "{}").default; } catch { return ""; }
  })() || Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  if (!url || !publishable || !secret) throw new Error("Thiếu cấu hình Supabase phía máy chủ.");
  return { url, publishable, secret };
}

Deno.serve(async (req: Request) => {
  
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);
  try {
    const { identifier, password } = await req.json();
    if (typeof identifier !== "string" || typeof password !== "string" || !identifier.trim() || !password) {
      return json({ error: "Nhập tên đăng nhập/email và mật khẩu." }, 400);
    }
    const loginId = identifier.trim().toLowerCase().slice(0, 254);
    const keys = getKeys();
    const admin = createClient(keys.url, keys.secret, { auth: { persistSession: false, autoRefreshToken: false } });
    let email = loginId;
    let profile: { id: string; role: string; is_suspended: boolean } | null = null;
    if (!loginId.includes("@")) {
      const { data, error } = await admin.from("profiles").select("id,role,is_suspended").eq("username", loginId).maybeSingle();
      if (error) throw error;
      profile = data;
    } else {
      const { data: users, error: listError } = await admin.auth.admin.listUsers({ page: 1, perPage: 1000 });
      if (listError) throw listError;
      const user = users.users.find(u => u.email?.toLowerCase() === loginId);
      if (user) {
        const { data, error } = await admin.from("profiles").select("id,role,is_suspended").eq("id", user.id).maybeSingle();
        if (error) throw error;
        profile = data;
      }
    }

    if (!profile) {
      return json({ error: "Email/tên đăng nhập này chưa có tài khoản. Hãy đăng ký trước rồi xác minh email." }, 404);
    }
    if (profile.role !== "admin") {
      return json({ error: "Tài khoản đã tồn tại nhưng chưa được cấp quyền quản trị." }, 403);
    }
    if (profile.is_suspended) {
      return json({ error: "Tài khoản quản trị đang bị khóa bởi chủ cửa hàng." }, 403);
    }

    const { data: account, error: accountError } = await admin.auth.admin.getUserById(profile.id);
    if (accountError || !account.user?.email) {
      return json({ error: "Không truy xuất được tài khoản Auth. Hãy liên hệ quản trị hệ thống." }, 500);
    }
    email = account.user.email.toLowerCase();

    // Email confirmation is separate from password failures and must never consume lockout attempts.
    if (!account.user.email_confirmed_at) {
      return json({ error: "Tài khoản đã được tạo nhưng email chưa xác minh. Hãy mở hộp thư và thư mục Spam, bấm liên kết xác minh rồi đăng nhập lại." }, 403);
    }

    // Always key the lockout by the canonical email, so username and email cannot bypass the same lock.
    const { data: guard, error: guardError } = await admin
      .from("admin_login_guard").select("failed_attempts,locked_at").eq("login_email", email).maybeSingle();
    if (guardError) throw guardError;
    if (guard?.locked_at) {
      return json({ error: "Tài khoản quản trị đã bị khóa sau 3 lần nhập sai. Cần khôi phục thủ công." }, 423);
    }

    const auth = createClient(keys.url, keys.publishable, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data, error } = await auth.auth.signInWithPassword({ email, password });
    const isAdmin = !error && !!data.user && profile.id === data.user.id;
    if (!isAdmin) {
      const { data: failures, error: failError } = await admin.rpc("admin_login_failure", { p_email: email });
      if (failError) throw failError;
      const state = Array.isArray(failures) ? failures[0] : failures;
      const locked = !!state?.locked_at || Number(state?.failed_attempts) >= 3;
      return json({
        error: locked
          ? "Đã nhập sai 3 lần. Tài khoản quản trị bị khóa và cần khôi phục thủ công."
          : "Mật khẩu không chính xác. Còn " + (3 - Number(state?.failed_attempts ?? 0)) + " lần thử."
      }, locked ? 423 : 401);
    }

    const { error: resetError } = await admin.rpc("admin_login_reset", { p_email: email });
    if (resetError) throw resetError;
    return json({ session: data.session, user: data.user });
  } catch (error) {
    return json({ error: error instanceof Error ? error.message : "Lỗi máy chủ xác thực." }, 500);
  }
});