// functions/api/fred/[[path]].js
//
// Cloudflare Pages Functions use file-based routing (different from Netlify's
// single-handler-plus-redirects setup). This file, sitting at
// functions/api/fred/[[path]].js, automatically handles every request to
// /api/fred/* — the [[path]] segment is a catch-all, so /api/fred/series/observations,
// /api/fred/series/search, etc. all land here without any extra config file needed.
//
// Call pattern from the client:
//   /api/fred/series/observations?series_id=DGS10
//   /api/fred/series/search?search_text=unemployment
//
// The FRED API key lives only here, server-side — never sent to the browser.

const FRED_API_KEY = "6e6dabfa357fe24c91587d3c2c8830bc";
const FRED_BASE = "https://api.stlouisfed.org/fred";

function corsHeaders() {
  return {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "GET, OPTIONS",
    "Access-Control-Allow-Headers": "Content-Type",
    "Content-Type": "application/json",
    "Cache-Control": "public, max-age=30"
  };
}

export async function onRequestOptions() {
  return new Response(null, { status: 200, headers: corsHeaders() });
}

export async function onRequestGet(context) {
  const { request, params } = context;

  // params.path is an array of the segments matched by [[path]], e.g.
  // for /api/fred/series/observations it's ["series", "observations"]
  const pathSegments = Array.isArray(params.path) ? params.path : (params.path ? [params.path] : []);
  const fredPath = pathSegments.join("/");

  if (!fredPath) {
    return new Response(
      JSON.stringify({ error: "Missing FRED endpoint path. Example: /api/fred/series/observations?series_id=DGS10" }),
      { status: 400, headers: corsHeaders() }
    );
  }

  const incomingUrl = new URL(request.url);
  const fredUrl = new URL(`${FRED_BASE}/${fredPath}`);

  for (const [key, value] of incomingUrl.searchParams.entries()) {
    fredUrl.searchParams.set(key, value);
  }
  fredUrl.searchParams.set("api_key", FRED_API_KEY);
  if (!fredUrl.searchParams.has("file_type")) {
    fredUrl.searchParams.set("file_type", "json");
  }

  try {
    const resp = await fetch(fredUrl.toString());
    const data = await resp.text();
    return new Response(data, { status: resp.status, headers: corsHeaders() });
  } catch (err) {
    return new Response(
      JSON.stringify({ error: "Upstream fetch to FRED failed", detail: String(err) }),
      { status: 502, headers: corsHeaders() }
    );
  }
}
