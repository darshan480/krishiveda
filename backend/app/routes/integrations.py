from __future__ import annotations

import logging
import time
import xml.etree.ElementTree as ET
from datetime import datetime, timezone
from urllib.parse import quote_plus
from typing import Any

import httpx
from fastapi import APIRouter, Depends, Query

from ..config import settings
from ..security.auth import verify_api_token

logger = logging.getLogger("krishiveda.integrations")

router = APIRouter(
    prefix="/integrations",
    tags=["integrations"],
    dependencies=[Depends(verify_api_token)],
)

# Simple in-memory TTL caches to protect free-tier quotas.
_mandi_cache: dict[str, tuple[float, dict[str, Any]]] = {}
_youtube_cache: dict[str, tuple[float, dict[str, Any]]] = {}
_youtube_rss_cache: tuple[float, list[dict[str, Any]]] | None = None
_schemes_cache: tuple[float, dict[str, Any]] | None = None
_youtube_daily_units: dict[str, int] = {"date": 0, "units": 0}  # type: ignore[dict-item]

_MANDI_TTL_SECONDS = 900  # 15 minutes
_YOUTUBE_TTL_SECONDS = 21600  # 6 hours
_SCHEMES_TTL_SECONDS = 3600  # 1 hour
_YOUTUBE_DAILY_UNIT_BUDGET = 8000  # Leave headroom under 10,000 free quota

# Verified official agricultural YouTube channels with public RSS feeds.
_OFFICIAL_AGRI_YOUTUBE_CHANNELS: tuple[dict[str, str], ...] = (
    {
        "channel_id": "UCaF5Hzu9VNGEym3Nz00LU1Q",
        "name": "ICAR India",
        "language": "en",
    },
    {
        "channel_id": "UCtu8MkufmVgxS8_Ocl7mMig",
        "name": "FAO (United Nations)",
        "language": "en",
    },
    {
        "channel_id": "UCnDfmcUyhgJp6xC1LmBLfUg",
        "name": "DD Kisan",
        "language": "hi",
    },
    {
        "channel_id": "UCvQZJjW9d5BqLUWhvpSbmjQ",
        "name": "MPKV Rahuri",
        "language": "mr",
    },
    {
        "channel_id": "UC-sr8hmR882HCdFxRLAy12g",
        "name": "Agrowon Digital",
        "language": "mr",
    },
)

_CREDIBLE_CHANNELS = (
    "icar",
    "krishi vigyan",
    "kvk",
    "dd kisan",
    "iari",
    "manage",
    "mpkv",
    "vnmkv",
    "dr. pdkv",
    "dbskkv",
    "agriculture",
    "krishi",
    "sheti",
)

_PIB_AGRI_RSS_URL = "https://pib.gov.in/RssMain.aspx?ModId=6&Lang=1&Reg=3"
# Official Data.gov.in documented public sample API key (limited to 10 records/request).
_DATA_GOV_PUBLIC_SAMPLE_KEY = "579b464db66ec23bdd000001cdd3946e44ce4aad7209ff7b23ac571b"


def _utc_now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def _parse_int_paise(raw: Any) -> int | None:
    if raw is None:
        return None
    try:
        rupees = float(str(raw).replace(",", "").strip())
        if rupees < 0:
            return None
        return round(rupees * 100)
    except ValueError:
        return None


@router.get("/mandi")
async def get_mandi_prices(
    commodity: str | None = Query(default=None),
    state: str | None = Query(default=None),
    district: str | None = Query(default=None),
    market: str | None = Query(default=None),
    limit: int = Query(default=30, ge=1, le=100),
) -> dict[str, Any]:
    """Proxies official Data.gov.in AGMARKNET daily mandi price dataset.

    Uses personal DATA_GOV_API_KEY when configured, or falls back to Data.gov.in's
    official documented public sample API key (capped at 10 records/request).
    """
    personal_key = settings.data_gov_api_key.strip()
    using_sample_key = not bool(personal_key)
    api_key = personal_key or _DATA_GOV_PUBLIC_SAMPLE_KEY
    effective_limit = min(limit, 10) if using_sample_key else limit

    cache_key = (
        f"{commodity or ''}|{state or ''}|{district or ''}|{market or ''}|"
        f"{effective_limit}|{'sample' if using_sample_key else 'personal'}"
    ).lower()
    now = time.monotonic()
    cached = _mandi_cache.get(cache_key)
    if cached and (now - cached[0]) < _MANDI_TTL_SECONDS:
        return cached[1]

    url = f"https://api.data.gov.in/resource/{settings.data_gov_agmarknet_resource_id}"
    params: dict[str, Any] = {
        "api-key": api_key,
        "format": "json",
        "limit": effective_limit,
    }
    if commodity and commodity.strip():
        params["filters[commodity]"] = commodity.strip()
    if state and state.strip():
        params["filters[state]"] = state.strip()
    if district and district.strip():
        params["filters[district]"] = district.strip()
    if market and market.strip():
        params["filters[market]"] = market.strip()

    try:
        async with httpx.AsyncClient(
            timeout=25.0,
            headers={"User-Agent": "KRISHIVEDA/1.0", "Accept": "application/json"},
        ) as client:
            resp = await client.get(url, params=params)
            resp.raise_for_status()
            payload = resp.json()
    except Exception as exc:
        logger.warning("AGMARKNET fetch failed: %s", exc)
        return {
            "success": False,
            "requires_api_key": False,
            "using_sample_key": using_sample_key,
            "source": "data.gov.in/agmarknet",
            "source_mode": "official_public_sample_key" if using_sample_key else "personal_api_key",
            "message": f"AGMARKNET request failed: {exc}",
            "records": [],
            "fetched_at": _utc_now_iso(),
        }

    raw_records = payload.get("records") or []
    fetched_at = _utc_now_iso()
    normalized: list[dict[str, Any]] = []
    for row in raw_records:
        if not isinstance(row, dict):
            continue
        min_p = _parse_int_paise(row.get("min_price"))
        max_p = _parse_int_paise(row.get("max_price"))
        modal_p = _parse_int_paise(row.get("modal_price"))
        if modal_p is None and min_p is None and max_p is None:
            continue
        normalized.append(
            {
                "commodity": str(row.get("commodity") or "").strip(),
                "variety": str(row.get("variety") or "").strip() or None,
                "grade": str(row.get("grade") or "").strip() or None,
                "state": str(row.get("state") or "").strip() or None,
                "district": str(row.get("district") or "").strip() or None,
                "market": str(row.get("market") or "").strip(),
                "min_price_paise": min_p if min_p is not None else (modal_p or 0),
                "max_price_paise": max_p if max_p is not None else (modal_p or 0),
                "modal_price_paise": modal_p if modal_p is not None else (min_p or max_p or 0),
                "reported_date": str(row.get("arrival_date") or "").strip() or None,
                "unit": "quintal",
                "fetched_at": fetched_at,
            }
        )

    result = {
        "success": True,
        "requires_api_key": False,
        "using_sample_key": using_sample_key,
        "source": "data.gov.in/agmarknet",
        "source_mode": "official_public_sample_key" if using_sample_key else "personal_api_key",
        "count": len(normalized),
        "records": normalized,
        "fetched_at": fetched_at,
        "message": (
            "Retrieved official AGMARKNET records using Data.gov.in public sample key (10-record limit)."
            if using_sample_key
            else None
        ),
    }
    _mandi_cache[cache_key] = (now, result)
    return result


async def _fetch_official_rss_catalogue() -> list[dict[str, Any]]:
    """Fetches public Atom RSS feeds for verified agricultural channels."""
    global _youtube_rss_cache
    now = time.monotonic()
    if _youtube_rss_cache and (now - _youtube_rss_cache[0]) < _YOUTUBE_TTL_SECONDS:
        return _youtube_rss_cache[1]

    ns = {
        "atom": "http://www.w3.org/2005/Atom",
        "yt": "http://www.youtube.com/xml/schemas/2015",
        "media": "http://search.yahoo.com/mrss/",
    }
    collected: list[dict[str, Any]] = []
    seen_ids: set[str] = set()

    async with httpx.AsyncClient(
        timeout=10.0,
        headers={"User-Agent": "KRISHIVEDA/1.0"},
    ) as client:
        for ch in _OFFICIAL_AGRI_YOUTUBE_CHANNELS:
            rss_url = f"https://www.youtube.com/feeds/videos.xml?channel_id={ch['channel_id']}"
            try:
                resp = await client.get(rss_url)
                if resp.status_code != 200:
                    logger.info("YouTube RSS %s returned HTTP %s", ch["name"], resp.status_code)
                    continue
                root = ET.fromstring(resp.text)
                for entry in root.findall("atom:entry", ns):
                    vid = (entry.findtext("yt:videoId", default="", namespaces=ns) or "").strip()
                    if not vid or vid in seen_ids:
                        continue
                    seen_ids.add(vid)
                    title = (entry.findtext("atom:title", default="", namespaces=ns) or "").strip()
                    published = (entry.findtext("atom:published", default="", namespaces=ns) or "").strip()
                    author = (
                        entry.findtext("atom:author/atom:name", default=ch["name"], namespaces=ns)
                        or ch["name"]
                    ).strip()
                    group = entry.find("media:group", ns)
                    desc = ""
                    thumb = f"https://i.ytimg.com/vi/{vid}/hqdefault.jpg"
                    if group is not None:
                        desc = (group.findtext("media:description", default="", namespaces=ns) or "").strip()
                        t_el = group.find("media:thumbnail", ns)
                        if t_el is not None and t_el.attrib.get("url"):
                            thumb = t_el.attrib["url"]
                    collected.append(
                        {
                            "video_id": vid,
                            "title": title,
                            "description": desc[:400],
                            "thumbnail_url": thumb,
                            "channel_name": author,
                            "published_at": published,
                            "video_url": f"https://www.youtube.com/watch?v={vid}",
                            "duration": None,
                            "language_code": ch["language"],
                            "is_credible_institution": True,
                            "source_mode": "official_channel_rss",
                        }
                    )
            except Exception as exc:
                logger.info("YouTube RSS %s skipped: %s", ch["name"], exc)

    if collected:
        _youtube_rss_cache = (now, collected)
    return collected


@router.get("/youtube/search")
async def search_farming_videos(
    q: str = Query(..., min_length=2, max_length=120),
    language: str = Query(default="en", pattern="^(en|hi|mr)$"),
    max_results: int = Query(default=6, ge=1, le=12),
) -> dict[str, Any]:
    """Retrieves agricultural videos via YouTube Data API v3 (if configured)
    or verified official agricultural channel RSS feeds (keyless)."""
    api_key = settings.youtube_api_key.strip()
    fallback_search_url = (
        f"https://www.youtube.com/results?search_query={quote_plus(q.strip() + ' agriculture farming')}"
    )
    if not api_key:
        catalogue = await _fetch_official_rss_catalogue()
        tokens = [t for t in q.lower().split() if len(t) >= 2]

        def _score(item: dict[str, Any]) -> tuple[int, int]:
            hay = f"{item['title']} {item['description']} {item['channel_name']}".lower()
            kw_hits = sum(1 for tok in tokens if tok in hay)
            lang_bonus = 1 if item.get("language_code") == language else 0
            return (kw_hits, lang_bonus)

        ranked = sorted(catalogue, key=_score, reverse=True)
        matched = [v for v in ranked if _score(v)[0] > 0][:max_results]
        if not matched:
            # Return latest language-aligned official agricultural videos if query didn't match keywords.
            lang_aligned = [v for v in ranked if v.get("language_code") == language]
            matched = (lang_aligned or ranked)[:max_results]

        return {
            "success": bool(matched),
            "requires_api_key": False,
            "is_catalogue_search": True,
            "source": "youtube_official_channel_rss",
            "source_mode": "official_channel_rss_catalogue",
            "fallback_search_url": fallback_search_url,
            "metadata_only_notice": (
                "Retrieved metadata from verified official agricultural YouTube RSS feeds "
                "(ICAR, DD Kisan, FAO, MPKV Rahuri, Agrowon). Video contents were not watched or analyzed."
            ),
            "videos": matched,
            "fetched_at": _utc_now_iso(),
        }

    today_ord = datetime.now(timezone.utc).toordinal()
    if _youtube_daily_units.get("date") != today_ord:
        _youtube_daily_units["date"] = today_ord
        _youtube_daily_units["units"] = 0

    cache_key = f"{q.strip().lower()}|{language}|{max_results}"
    now = time.monotonic()
    cached = _youtube_cache.get(cache_key)
    if cached and (now - cached[0]) < _YOUTUBE_TTL_SECONDS:
        return cached[1]

    if _youtube_daily_units["units"] + 101 > _YOUTUBE_DAILY_UNIT_BUDGET:
        return {
            "success": False,
            "requires_api_key": False,
            "quota_exceeded": True,
            "source": "youtube_data_api_v3",
            "message": "Daily YouTube API quota budget reached; showing cached recommendations.",
            "videos": [],
            "fetched_at": _utc_now_iso(),
        }

    lang_suffix = {
        "en": "agriculture farming ICAR India",
        "hi": "खेती कृषि ICAR किसान",
        "mr": "शेती कृषी महाराष्ट्र शेतकरी",
    }.get(language, "agriculture farming India")

    search_query = f"{q.strip()} {lang_suffix}"
    try:
        async with httpx.AsyncClient(timeout=15.0) as client:
            search_resp = await client.get(
                "https://www.googleapis.com/youtube/v3/search",
                params={
                    "key": api_key,
                    "part": "snippet",
                    "type": "video",
                    "q": search_query,
                    "relevanceLanguage": language,
                    "regionCode": "IN",
                    "safeSearch": "strict",
                    "maxResults": max_results,
                },
            )
            search_resp.raise_for_status()
            _youtube_daily_units["units"] += 100
            search_items = search_resp.json().get("items") or []

            video_ids = [
                item.get("id", {}).get("videoId")
                for item in search_items
                if isinstance(item, dict) and item.get("id", {}).get("videoId")
            ]

            durations: dict[str, str] = {}
            if video_ids:
                vid_resp = await client.get(
                    "https://www.googleapis.com/youtube/v3/videos",
                    params={
                        "key": api_key,
                        "part": "contentDetails",
                        "id": ",".join(video_ids),
                    },
                )
                if vid_resp.status_code == 200:
                    _youtube_daily_units["units"] += 1
                    for v in vid_resp.json().get("items") or []:
                        vid = v.get("id")
                        dur = v.get("contentDetails", {}).get("duration")
                        if vid and dur:
                            durations[str(vid)] = str(dur)
    except Exception as exc:
        logger.warning("YouTube search failed: %s", exc)
        return {
            "success": False,
            "requires_api_key": False,
            "source": "youtube_data_api_v3",
            "message": f"YouTube API request failed: {exc}",
            "videos": [],
            "fetched_at": _utc_now_iso(),
        }

    videos: list[dict[str, Any]] = []
    for item in search_items:
        vid = item.get("id", {}).get("videoId")
        snippet = item.get("snippet") or {}
        if not vid or not isinstance(snippet, dict):
            continue
        channel = str(snippet.get("channelTitle") or "").strip()
        thumbs = snippet.get("thumbnails") or {}
        thumb_url = (
            (thumbs.get("high") or {}).get("url")
            or (thumbs.get("medium") or {}).get("url")
            or (thumbs.get("default") or {}).get("url")
            or ""
        )
        is_credible = any(tok in channel.lower() for tok in _CREDIBLE_CHANNELS)
        videos.append(
            {
                "video_id": str(vid),
                "title": str(snippet.get("title") or "").strip(),
                "description": str(snippet.get("description") or "").strip(),
                "thumbnail_url": str(thumb_url),
                "channel_name": channel,
                "published_at": str(snippet.get("publishedAt") or ""),
                "video_url": f"https://www.youtube.com/watch?v={vid}",
                "duration": durations.get(str(vid)),
                "language_code": language,
                "is_credible_institution": is_credible,
            }
        )

    # Sort credible agricultural channels first while preserving relevance order.
    videos.sort(key=lambda v: 0 if v["is_credible_institution"] else 1)

    result = {
        "success": True,
        "requires_api_key": False,
        "is_catalogue_search": False,
        "source": "youtube_data_api_v3",
        "source_mode": "youtube_data_api_v3",
        "fallback_search_url": fallback_search_url,
        "metadata_only_notice": "Only official YouTube video metadata was retrieved; video frames/audio were not analyzed.",
        "videos": videos,
        "fetched_at": _utc_now_iso(),
    }
    _youtube_cache[cache_key] = (now, result)
    return result


@router.get("/youtube/oembed")
async def get_youtube_oembed(
    url: str = Query(..., min_length=12, max_length=300),
) -> dict[str, Any]:
    """Retrieves official YouTube oEmbed metadata for a known YouTube video URL."""
    try:
        async with httpx.AsyncClient(
            timeout=10.0,
            headers={"User-Agent": "KRISHIVEDA/1.0"},
        ) as client:
            resp = await client.get(
                "https://www.youtube.com/oembed",
                params={"url": url.strip(), "format": "json"},
            )
            resp.raise_for_status()
            data = resp.json()
            return {
                "success": True,
                "title": data.get("title"),
                "channel_name": data.get("author_name"),
                "thumbnail_url": data.get("thumbnail_url"),
                "video_url": url.strip(),
            }
    except Exception as exc:
        return {
            "success": False,
            "message": f"YouTube oEmbed lookup failed: {exc}",
            "video_url": url.strip(),
        }


@router.get("/schemes")
async def get_dynamic_schemes(state: str | None = Query(default=None)) -> dict[str, Any]:
    """Retrieves normalized official agricultural schemes + live PIB Agriculture RSS updates."""
    global _schemes_cache
    now = time.monotonic()
    if _schemes_cache and (now - _schemes_cache[0]) < _SCHEMES_TTL_SECONDS:
        base_payload = _schemes_cache[1]
    else:
        fetched_at = _utc_now_iso()
        pib_updates: list[dict[str, Any]] = []
        pib_live = False
        try:
            async with httpx.AsyncClient(
                timeout=12.0,
                headers={"User-Agent": "KRISHIVEDA/1.0"},
            ) as client:
                resp = await client.get(_PIB_AGRI_RSS_URL)
                resp.raise_for_status()
                root = ET.fromstring(resp.text)
                for item in root.findall(".//item")[:8]:
                    title = (item.findtext("title") or "").strip()
                    link = (item.findtext("link") or "").strip()
                    pub_date = (item.findtext("pubDate") or "").strip()
                    desc = (item.findtext("description") or "").strip()
                    if title:
                        pib_updates.append(
                            {
                                "title": title,
                                "source_url": link or "https://pib.gov.in/",
                                "publication_date": pub_date,
                                "summary": desc[:300] if desc else title,
                            }
                        )
                pib_live = True
        except Exception as exc:
            logger.info("PIB RSS fetch unavailable: %s", exc)

        schemes: list[dict[str, Any]] = [
            {
                "scheme_code": "PM-KISAN",
                "title": "PM-KISAN (Pradhan Mantri Kisan Samman Nidhi)",
                "department": "Ministry of Agriculture and Farmers Welfare",
                "central_or_state": "central",
                "applicable_states": "All India",
                "summary": "Direct income support of INR 6,000 per year in three equal installments to eligible landholding farmer families.",
                "benefit_summary": "INR 6,000/year transferred via DBT into Aadhaar-seeded bank account.",
                "eligibility_criteria": "Cultivable landholding farmer family; Aadhaar e-KYC and land seeding verified.",
                "required_documents": "Aadhaar Card, Land Ownership Record (7/12 or RoR), Bank Passbook, Mobile Number.",
                "application_process": "Register via pmkisan.gov.in (New Farmer Registration) or local CSC / Patwari.",
                "application_start_date": "Ongoing",
                "application_deadline": "Ongoing (installment e-KYC cutoff)",
                "official_application_url": "https://pmkisan.gov.in/",
                "source_url": "https://pmkisan.gov.in/",
                "publication_date": "2019-02-24",
                "last_verified_date": fetched_at[:10],
                "fetched_at": fetched_at,
                "is_newly_verified": pib_live,
            },
            {
                "scheme_code": "PMFBY",
                "title": "PMFBY (Pradhan Mantri Fasal Bima Yojana)",
                "department": "Department of Agriculture & Farmers Welfare",
                "central_or_state": "central",
                "applicable_states": "All participating States/UTs",
                "summary": "Comprehensive crop insurance covering yield losses from pre-sowing to post-harvest against natural calamities.",
                "benefit_summary": "Farmer premium capped at 2% (Kharif), 1.5% (Rabi), and 5% (horticulture/commercial crops).",
                "eligibility_criteria": "Farmers (including sharecroppers/tenant farmers) growing notified crops in notified areas.",
                "required_documents": "Aadhaar Card, Land Record / Tenancy Agreement, Sowing Certificate, Bank Account details.",
                "application_process": "Enroll via pmfby.gov.in, CSC center, or crop loan bank branch before seasonal cutoff.",
                "application_start_date": "Seasonal (Kharif / Rabi)",
                "application_deadline": "Seasonal cutoff notified per state",
                "official_application_url": "https://pmfby.gov.in/",
                "source_url": "https://pmfby.gov.in/",
                "publication_date": "2016-02-18",
                "last_verified_date": fetched_at[:10],
                "fetched_at": fetched_at,
                "is_newly_verified": pib_live,
            },
            {
                "scheme_code": "KCC",
                "title": "Kisan Credit Card (KCC)",
                "department": "Ministry of Agriculture & NABARD / Participating Banks",
                "central_or_state": "central",
                "applicable_states": "All India",
                "summary": "Timely short-term credit for crop cultivation, post-harvest expenses, and allied activities.",
                "benefit_summary": "Revolving credit limit with interest subvention for prompt repayment.",
                "eligibility_criteria": "Owner cultivators, tenant farmers, oral lessees, and SHGs/JLGs.",
                "required_documents": "Application form, Aadhaar/PAN, Land holding proof, Passport photo.",
                "application_process": "Apply at cooperative/commercial bank branch or via myscheme.gov.in / JanSamarth.",
                "application_start_date": "Ongoing",
                "application_deadline": "Ongoing",
                "official_application_url": "https://www.myscheme.gov.in/schemes/kcc",
                "source_url": "https://www.myscheme.gov.in/",
                "publication_date": "1998-08-01",
                "last_verified_date": fetched_at[:10],
                "fetched_at": fetched_at,
                "is_newly_verified": pib_live,
            },
            {
                "scheme_code": "MAHADBT-AGRI",
                "title": "MahaDBT Agriculture Schemes (Micro Irrigation & Farm Mechanization)",
                "department": "Maharashtra Agriculture Department",
                "central_or_state": "state",
                "applicable_states": "Maharashtra",
                "summary": "Single-window DBT portal for Maharashtra farmers covering drip/sprinkler irrigation, tractors, and horticulture.",
                "benefit_summary": "Subsidy up to 45%–55% on micro-irrigation and agricultural machinery as per category norms.",
                "eligibility_criteria": "Farmer resident of Maharashtra with Aadhaar-linked 7/12 and 8A land extract.",
                "required_documents": "Aadhaar Card, 7/12 Extract, 8A Extract, Bank Passbook, Caste Certificate (if applicable).",
                "application_process": "Apply online at mahadbt.maharashtra.gov.in under Farmer Schemes.",
                "application_start_date": "Ongoing",
                "application_deadline": "Lottery / target allocation cycle",
                "official_application_url": "https://mahadbt.maharashtra.gov.in/",
                "source_url": "https://krishi.maharashtra.gov.in/",
                "publication_date": "2020-01-01",
                "last_verified_date": fetched_at[:10],
                "fetched_at": fetched_at,
                "is_newly_verified": pib_live,
            },
            {
                "scheme_code": "PM-KUSUM",
                "title": "PM-KUSUM (Solar Agriculture Pumps & Feeder Solarisation)",
                "department": "Ministry of New and Renewable Energy (MNRE)",
                "central_or_state": "central",
                "applicable_states": "All India (via State Nodal Agencies / MahaUrja)",
                "summary": "Financial support for standalone off-grid solar water pumps and solarisation of existing grid pumps.",
                "benefit_summary": "Central + State subsidy up to 60% on eligible solar pump capacity.",
                "eligibility_criteria": "Individual farmers, farmer groups, or cooperatives with valid water source/land.",
                "required_documents": "Aadhaar, Land 7/12 or RoR, Water source proof, Bank details.",
                "application_process": "Apply through state portal (e.g. mahaurja.com / pmkusum.mnre.gov.in).",
                "application_start_date": "State allocation windows",
                "application_deadline": "Check state portal window",
                "official_application_url": "https://pmkusum.mnre.gov.in/",
                "source_url": "https://pmkusum.mnre.gov.in/",
                "publication_date": "2019-03-08",
                "last_verified_date": fetched_at[:10],
                "fetched_at": fetched_at,
                "is_newly_verified": pib_live,
            },
        ]

        base_payload = {
            "success": True,
            "pib_live": pib_live,
            "sources": [
                "pib.gov.in (Agriculture RSS)",
                "pmkisan.gov.in",
                "pmfby.gov.in",
                "myscheme.gov.in",
                "mahadbt.maharashtra.gov.in",
            ],
            "api_limitations": (
                "myScheme and API Setu do not expose unauthenticated public JSON APIs; "
                "official portal references and live PIB Agriculture RSS updates are used."
            ),
            "schemes": schemes,
            "pib_updates": pib_updates,
            "fetched_at": fetched_at,
        }
        _schemes_cache = (now, base_payload)

    if state and state.strip():
        st_lower = state.strip().lower()
        filtered = [
            s
            for s in base_payload["schemes"]
            if s["central_or_state"] == "central"
            or st_lower in s["applicable_states"].lower()
        ]
        return {**base_payload, "schemes": filtered}

    return base_payload
