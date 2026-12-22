"""Anonymous scam-report API backed by SQLite."""

import os
import sqlite3
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from pathlib import Path
from typing import Annotated

from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, ConfigDict, Field


DATABASE_PATH = Path(
    os.environ.get(
        "PAYSAFE_DATABASE",
        str(Path(__file__).resolve().parent / "paysafe.db"),
    )
)
SCAM_TYPES = {
    "collect_request",
    "kyc_expiry",
    "prize",
    "fake_refund",
    "account_block",
    "lookalike_link",
    "other_scam",
}
LANGUAGES = {
    "English",
    "Hindi",
    "Telugu",
    "Tamil",
    "Hinglish",
    "Tanglish",
    "Tenglish",
}
BLOCKLIST = [
    {"value": "tinyurl.com", "kind": "shortened_domain"},
    {"value": "bit.ly", "kind": "shortened_domain"},
    {"value": "paytm-support.example", "kind": "lookalike_domain"},
    {"value": "sbi-kyc.example", "kind": "lookalike_domain"},
]
DEMO_REPORTS = [
    ("Maharashtra", "collect_request", "Hindi", 48),
    ("Maharashtra", "fake_refund", "Hinglish", 31),
    ("Karnataka", "kyc_expiry", "English", 42),
    ("Karnataka", "lookalike_link", "English", 27),
    ("Tamil Nadu", "prize", "Tamil", 36),
    ("Tamil Nadu", "collect_request", "Tanglish", 22),
    ("Telangana", "account_block", "Telugu", 39),
    ("Telangana", "fake_refund", "Tenglish", 18),
    ("Uttar Pradesh", "kyc_expiry", "Hindi", 51),
    ("Uttar Pradesh", "prize", "Hinglish", 29),
    ("Delhi", "lookalike_link", "English", 34),
    ("Delhi", "collect_request", "Hindi", 24),
    ("West Bengal", "fake_refund", "English", 21),
    ("West Bengal", "account_block", "Hindi", 17),
]


def connect():
    connection = sqlite3.connect(DATABASE_PATH, timeout=10)
    connection.row_factory = sqlite3.Row
    connection.execute("PRAGMA journal_mode=WAL")
    connection.execute("PRAGMA busy_timeout=10000")
    return connection


def initialize_database():
    DATABASE_PATH.parent.mkdir(parents=True, exist_ok=True)
    with connect() as connection:
        connection.execute(
            """
            CREATE TABLE IF NOT EXISTS reports (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                region TEXT NOT NULL,
                scam_type TEXT NOT NULL,
                language TEXT NOT NULL,
                count INTEGER NOT NULL CHECK(count > 0),
                created_at TEXT NOT NULL
            )
            """
        )
        connection.execute(
            """
            CREATE TABLE IF NOT EXISTS blocklist (
                value TEXT PRIMARY KEY,
                kind TEXT NOT NULL
            )
            """
        )
        existing = connection.execute("SELECT COUNT(*) FROM reports").fetchone()[0]
        if existing == 0:
            now = datetime.now(timezone.utc).isoformat()
            connection.executemany(
                """
                INSERT INTO reports(region, scam_type, language, count, created_at)
                VALUES (?, ?, ?, ?, ?)
                """,
                [(region, scam_type, language, count, now) for region, scam_type, language, count in DEMO_REPORTS],
            )
        connection.executemany(
            "INSERT OR IGNORE INTO blocklist(value, kind) VALUES (?, ?)",
            [(entry["value"], entry["kind"]) for entry in BLOCKLIST],
        )


@asynccontextmanager
async def lifespan(_: FastAPI):
    initialize_database()
    yield


app = FastAPI(title="PaySafe Saathi Anonymous Reports API", lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=os.environ.get(
        "PAYSAFE_CORS_ORIGINS",
        "http://localhost:5173,http://127.0.0.1:5173",
    ).split(","),
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type"],
)


class ReportInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    region: str = Field(min_length=1, max_length=80, pattern=r"^[\w .'-]+$")
    scam_type: str = Field(min_length=1, max_length=40)
    language: str = Field(min_length=1, max_length=20)
    count: int = Field(default=1, gt=0, le=1_000_000)


def _validate_categories(report: ReportInput):
    if not report.region.strip():
        raise HTTPException(status_code=422, detail="region must not be blank")
    if report.scam_type not in SCAM_TYPES:
        raise HTTPException(status_code=422, detail="Unsupported scam_type")
    if report.language not in LANGUAGES:
        raise HTTPException(status_code=422, detail="Unsupported language")


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/report", status_code=201)
def create_report(report: ReportInput):
    _validate_categories(report)
    timestamp = datetime.now(timezone.utc).isoformat()
    with connect() as connection:
        cursor = connection.execute(
            """
            INSERT INTO reports(region, scam_type, language, count, created_at)
            VALUES (?, ?, ?, ?, ?)
            """,
            (report.region.strip(), report.scam_type, report.language, report.count, timestamp),
        )
    return {"id": cursor.lastrowid, "accepted": report.count, "created_at": timestamp}


@app.get("/stats")
def get_stats(
    limit: Annotated[int, Query(ge=1, le=100)] = 20,
):
    with connect() as connection:
        total = connection.execute("SELECT COALESCE(SUM(count), 0) FROM reports").fetchone()[0]
        by_region = connection.execute(
            """
            SELECT region, SUM(count) AS count FROM reports
            GROUP BY region ORDER BY count DESC, region
            """
        ).fetchall()
        by_type = connection.execute(
            """
            SELECT scam_type, SUM(count) AS count FROM reports
            GROUP BY scam_type ORDER BY count DESC, scam_type
            """
        ).fetchall()
        by_language = connection.execute(
            """
            SELECT language, SUM(count) AS count FROM reports
            GROUP BY language ORDER BY count DESC, language
            """
        ).fetchall()
        recent = connection.execute(
            """
            SELECT id, region, scam_type, language, count, created_at
            FROM reports ORDER BY id DESC LIMIT ?
            """,
            (limit,),
        ).fetchall()
    return {
        "total_blocked": total,
        "by_region": [dict(row) for row in by_region],
        "by_type": [dict(row) for row in by_type],
        "by_language": [dict(row) for row in by_language],
        "recent": [dict(row) for row in recent],
    }


@app.get("/blocklist")
def get_blocklist():
    with connect() as connection:
        entries = connection.execute(
            "SELECT value, kind FROM blocklist ORDER BY kind, value"
        ).fetchall()
    return {"items": [dict(row) for row in entries]}
