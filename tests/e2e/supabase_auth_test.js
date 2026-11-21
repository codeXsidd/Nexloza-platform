#!/usr/bin/env node
/**
 * NexIoza Supabase Auth & RLS Verification
 *
 * Tests authentication, profile creation, organization isolation,
 * and RLS policy enforcement against a live Supabase instance.
 *
 * Usage:
 *   node supabase_auth_test.js
 *
 * Environment:
 *   SUPABASE_URL       — Project URL (required)
 *   SUPABASE_ANON_KEY  — Publishable/anon key (required)
 */

const SUPABASE_URL = process.env.SUPABASE_URL;
const SUPABASE_ANON_KEY = process.env.SUPABASE_ANON_KEY;

if (!SUPABASE_URL || !SUPABASE_ANON_KEY) {
  console.error("Set SUPABASE_URL and SUPABASE_ANON_KEY environment variables");
  process.exit(1);
}

const results = { passed: 0, failed: 0, tests: [] };

function report(name, passed, detail) {
  results.tests.push({ name, passed, detail });
  if (passed) results.passed++;
  else results.failed++;
  console.log(`${passed ? "PASS" : "FAIL"} — ${name}${detail ? ": " + detail : ""}`);
}

async function supabaseRequest(path, options = {}) {
  const url = `${SUPABASE_URL}${path}`;
  const headers = {
    apikey: SUPABASE_ANON_KEY,
    "Content-Type": "application/json",
    ...options.headers,
  };
  const res = await fetch(url, { ...options, headers });
  const body = await res.text();
  let json;
  try { json = JSON.parse(body); } catch { json = body; }
  return { status: res.status, json, ok: res.ok };
}

async function signUp(email, password) {
  return supabaseRequest("/auth/v1/signup", {
    method: "POST",
    body: JSON.stringify({ email, password }),
  });
}

async function signIn(email, password) {
  return supabaseRequest("/auth/v1/token?grant_type=password", {
    method: "POST",
    body: JSON.stringify({ email, password }),
  });
}

async function restQuery(table, token, query = "") {
  return supabaseRequest(`/rest/v1/${table}?${query}`, {
    headers: {
      Authorization: `Bearer ${token}`,
      Prefer: "return=representation",
    },
  });
}

async function restInsert(table, token, data) {
  return supabaseRequest(`/rest/v1/${table}`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${token}`,
      Prefer: "return=representation",
    },
    body: JSON.stringify(data),
  });
}

const testEmail1 = `nexloza.test.${Date.now()}a@gmail.com`;
const testEmail2 = `nexloza.test.${Date.now()}b@gmail.com`;
const testPassword = "TestPass123!";

async function run() {
  console.log("=== NexIoza Supabase Auth & RLS Tests ===\n");
  console.log(`URL: ${SUPABASE_URL}`);
  console.log(`User 1: ${testEmail1}`);
  console.log(`User 2: ${testEmail2}\n`);

  // Test 1: Sign up user 1
  const signup1 = await signUp(testEmail1, testPassword);
  report("Sign up user 1", signup1.ok, signup1.ok ? "created" : JSON.stringify(signup1.json));

  // Test 2: Sign up user 2
  const signup2 = await signUp(testEmail2, testPassword);
  report("Sign up user 2", signup2.ok, signup2.ok ? "created" : JSON.stringify(signup2.json));

  // Test 3: Sign in user 1
  const signin1 = await signIn(testEmail1, testPassword);
  report("Sign in user 1", signin1.ok && signin1.json.access_token, signin1.ok ? "got token" : JSON.stringify(signin1.json));
  const token1 = signin1.json?.access_token;

  // Test 4: Sign in user 2
  const signin2 = await signIn(testEmail2, testPassword);
  report("Sign in user 2", signin2.ok && signin2.json.access_token, signin2.ok ? "got token" : JSON.stringify(signin2.json));
  const token2 = signin2.json?.access_token;

  if (!token1 || !token2) {
    console.log("\nCannot continue without auth tokens. Aborting.");
    printSummary();
    return;
  }

  // Test 5: Profile auto-created for user 1
  const profile1 = await restQuery("profiles", token1, `select=id,email,display_name`);
  report("Profile auto-created for user 1", profile1.ok && Array.isArray(profile1.json) && profile1.json.length > 0, `${profile1.json?.length || 0} profile(s)`);

  // Test 6: User 1 can only see own profile
  report("User 1 sees only own profile", profile1.json?.length === 1, `expected 1, got ${profile1.json?.length}`);

  // Test 7: Create organization as user 1
  const org1 = await restInsert("organizations", token1, { name: `Test Org ${Date.now()}`, slug: `test-org-${Date.now()}` });
  report("User 1 creates organization", org1.ok, org1.ok ? `id: ${org1.json?.[0]?.id}` : JSON.stringify(org1.json));
  const orgId1 = org1.json?.[0]?.id;

  // Test 8: User 2 cannot see user 1's organization
  if (orgId1) {
    const org2view = await restQuery("organizations", token2, `id=eq.${orgId1}`);
    report("User 2 cannot see user 1's org (RLS)", org2view.ok && org2view.json?.length === 0, `rows: ${org2view.json?.length}`);
  }

  // Test 9: Unauthenticated request denied
  const noAuth = await supabaseRequest("/rest/v1/organizations?select=id", {
    headers: { Prefer: "return=representation" },
  });
  report("Unauthenticated request returns 0 rows or error", noAuth.json?.length === 0 || !noAuth.ok, `status: ${noAuth.status}`);

  // Test 10: Edge function health check
  const fnCheck = await supabaseRequest("/functions/v1/device-auth", {
    method: "POST",
    body: JSON.stringify({ username: "test", password: "test" }),
  });
  report("Edge function (device-auth) responds", fnCheck.status !== 500, `status: ${fnCheck.status}`);

  // Test 11: Storage bucket accessible
  const storageCheck = await supabaseRequest("/storage/v1/bucket/avatars", {
    headers: { Authorization: `Bearer ${token1}` },
  });
  report("Storage bucket (avatars) exists", storageCheck.ok, `status: ${storageCheck.status}`);

  printSummary();
}

function printSummary() {
  console.log(`\n=== SUMMARY ===`);
  console.log(`Passed: ${results.passed}`);
  console.log(`Failed: ${results.failed}`);
  console.log(`Total:  ${results.tests.length}`);
  console.log(`Result: ${results.failed === 0 ? "ALL PASS" : "FAILURES DETECTED"}`);
  process.exit(results.failed === 0 ? 0 : 1);
}

run().catch((err) => {
  console.error("Fatal:", err);
  process.exit(1);
});
