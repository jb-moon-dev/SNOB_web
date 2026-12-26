const ALLOWED_ORIGIN =
  "https://jb-moon-dev.github.io";

const API_BASE =
  "https://apis.data.go.kr";


// API별 캐시 유지 시간 (초)
const ROUTES = new Map([
  ["/B551011/KorService2/ldongCode2", 86400],
  ["/B551011/KorService2/areaBasedList2", 3600],
  ["/B551011/KorService2/detailImage2", 86400],
  ["/B551011/TatsCnctrRateService/tatsCnctrRatedList", 3600]
]);

const COMMON_PARAMS = [
  "MobileOS",
  "MobileApp",
  "_type",
  "pageNo",
  "numOfRows"
];

const ROUTE_PARAMS = {
  ldongCode2: ["lDongRegnCd"],

  areaBasedList2: [
    "contentTypeId",
    "lDongRegnCd",
    "lDongSignguCd"
  ],

  detailImage2: [
    "contentId",
    "imageYN"
  ],

  tatsCnctrRatedList: [
    "areaCd",
    "signguCd"
  ]
};

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": ALLOWED_ORIGIN,
  "Access-Control-Allow-Methods": "GET, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
  "Access-Control-Expose-Headers": "X-SNOB-Cache"
};


function json(data, status = 200) {
  return Response.json(data, {
    status,
    headers: {
      ...CORS_HEADERS,
      "Cache-Control": "no-store"
    }
  });
}


export default {
  async fetch(request, env, ctx) {

    const url = new URL(request.url);
    const origin = request.headers.get("Origin");

    if (origin && origin !== ALLOWED_ORIGIN) {
      return json({ error: "Origin not allowed" }, 403);
    }

    if (request.method === "OPTIONS") {
      return new Response(null, {
        status: 204,
        headers: CORS_HEADERS
      });
    }

    if (request.method !== "GET") {
      return json({ error: "Method not allowed" }, 405);
    }


    // 서버 상태 확인
    if (url.pathname === "/") {
      return json({
        service: "SNOB API",
        status: "running",
        apiKeyConfigured: Boolean(env.TOUR_API_KEY)
      });
    }


    // 허용된 API만 호출
    const ttl = ROUTES.get(url.pathname);

    if (!ttl) {
      return json({ error: "Invalid API endpoint" }, 404);
    }

    if (!env.TOUR_API_KEY) {
      return json({ error: "API key not configured" }, 500);
    }


    // 기존 API별 파라미터 유지
    const endpoint = url.pathname.split("/").pop();

    const allowedParams = new Set([
      ...COMMON_PARAMS,
      ...ROUTE_PARAMS[endpoint]
    ]);

    url.searchParams.delete("serviceKey");

    for (const [name, value] of url.searchParams) {
      if (
        !allowedParams.has(name) ||
        url.searchParams.getAll(name).length !== 1 ||
        value.length > 30
      ) {
        return json({ error: "Invalid parameter" }, 400);
      }
    }

    url.searchParams.set("_type", "json");
    url.searchParams.sort();


    // 요청별 캐시 확인
    const cache = caches.default;

    const cacheKey = new Request(url.toString(), {
      method: "GET"
    });

    const cachedResponse = await cache.match(cacheKey);

    if (cachedResponse) {
      const response = new Response(
        cachedResponse.body,
        cachedResponse
      );

      response.headers.set("X-SNOB-Cache", "HIT");
      response.headers.set("Cache-Control", "no-store");

      return response;
    }

    // 과도한 API 호출 제한
    const clientIp =
      request.headers.get("CF-Connecting-IP") ??
      "unknown";

    const { success } =
      await env.SNOB_RATE_LIMITER.limit({
        key: clientIp
      });

    if (!success) {
      return json({
        error: "Too many requests"
      }, 429);
    }

    // 한국관광공사 API 연결
    const apiUrl = new URL(
      API_BASE + url.pathname
    );

    apiUrl.search = url.search;

    apiUrl.searchParams.set(
      "serviceKey",
      env.TOUR_API_KEY
    );


    try {

      const apiResponse = await fetch(apiUrl.toString(), {
        redirect: "error"
      });

if (!apiResponse.ok) {

  const errorBody = await apiResponse.text();

  console.log(
  "TourAPI error:",
  errorBody
    .replaceAll(env.TOUR_API_KEY, "[REDACTED]")
    .replaceAll(
      encodeURIComponent(env.TOUR_API_KEY),
      "[REDACTED]"
    )
    .slice(0, 500)
  );

  let errorCode =
    errorBody.match(
      /<returnReasonCode>\s*(\d+)\s*<\/returnReasonCode>/
    )?.[1] ?? null;

  try {
    const data = JSON.parse(errorBody);

    const code = String(
      data?.response?.header?.resultCode ?? ""
    );

    if (/^\d+$/.test(code)) {
      errorCode = code;
    }
  } catch {}

  return json({
    error: "TourAPI request failed",
    upstreamStatus: apiResponse.status,
    errorCode,
    contentType: apiResponse.headers.get("Content-Type")
  }, 502);
}

      const body = await apiResponse.text();
      const data = JSON.parse(body);

const errorHeader =
  data?.OpenAPI_ServiceResponse?.cmmMsgHeader;

const resultCode = String(
  data?.response?.header?.resultCode ??
  errorHeader?.returnReasonCode ??
  data?.resultCode ??
  ""
);

if (
  !["0000", "00", "0"].includes(resultCode) ||
  data?.response?.body == null
) {
  return json({
    error: "TourAPI returned an error",
    resultCode,
    upstreamStatus: apiResponse.status,
    responseKeys: Object.keys(data ?? {}),
    headerKeys: Object.keys(
      data?.response?.header ?? {}
    ),
    hasItems:
      data?.response?.body?.items != null,
      errorMessage: String(
        errorHeader?.errMsg ??
        data?.resultMsg ??
        ""
      ).replaceAll(
        env.TOUR_API_KEY,
        "[REDACTED]"
      )
  }, 502);
}

      const response = new Response(body, {
        status: 200,
        headers: {
          ...CORS_HEADERS,
          "Content-Type": "application/json; charset=utf-8",
          "Cache-Control": `public, max-age=${ttl}`,
          "X-SNOB-Cache": "MISS"
        }
      });

      ctx.waitUntil(
        cache.put(cacheKey, response.clone()).catch(() => {})
      );

      response.headers.set("Cache-Control", "no-store");

      return response;

    } catch {
      return json({
        error: "Failed to connect to TourAPI"
      }, 502);
    }
  }
};
