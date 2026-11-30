// Supabase Edge Function: verify-staff-invite
// Configure SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY and STAFF_CODE_PEPPER as function secrets.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { crypto } from "https://deno.land/std@0.224.0/crypto/mod.ts";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods": "POST, OPTIONS" };
const hex = (bytes: Uint8Array) => [...bytes].map(x => x.toString(16).padStart(2,"0")).join("");
async function digest(value: string) { const data = new TextEncoder().encode(value); return hex(new Uint8Array(await crypto.subtle.digest("SHA-256", data))); }
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return Response.json({ error: "Method not allowed" }, { status: 405, headers: cors });
  try {
    const auth = req.headers.get("Authorization");
    if (!auth) return Response.json({ error: "Sign in first" }, { status: 401, headers: cors });
    const url = Deno.env.get("SUPABASE_URL")!;
    const anon = Deno.env.get("SUPABASE_ANON_KEY")!;
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const pepper = Deno.env.get("STAFF_CODE_PEPPER")!;
    const userClient = createClient(url, anon, { global: { headers: { Authorization: auth } } });
    const { data: { user } } = await userClient.auth.getUser();
    if (!user?.email) return Response.json({ error: "Verified account required" }, { status: 401, headers: cors });
    const body = await req.json();
    const code = String(body.code ?? "").trim();
    if (code.length < 12 || code.length > 128) return Response.json({ error: "Invalid invitation" }, { status: 400, headers: cors });
    const admin = createClient(url, service);
    const codeHash = await digest(`${pepper}:${code}`);
    const { data: invite, error } = await admin.from("staff_invites").select("id,role,expires_at,redeemed_at,email").eq("email", user.email.toLowerCase()).eq("code_hash", codeHash).is("redeemed_at", null).gt("expires_at", new Date().toISOString()).maybeSingle();
    if (error || !invite) return Response.json({ error: "Invitation is invalid, expired, or already used" }, { status: 403, headers: cors });
    const { error: redeemError } = await admin.from("staff_invites").update({ redeemed_at: new Date().toISOString() }).eq("id", invite.id).is("redeemed_at", null);
    if (redeemError) throw redeemError;
    const { error: profileError } = await admin.from("profiles").upsert({ id: user.id, full_name: String(body.full_name ?? user.email.split("@")[0]), role: invite.role, approval_status: "approved" });
    if (profileError) throw profileError;
    return Response.json({ ok: true, role: invite.role }, { headers: cors });
  } catch (e) {
    console.error(e);
    return Response.json({ error: "Unable to verify invitation" }, { status: 500, headers: cors });
  }
});
