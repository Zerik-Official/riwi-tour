"""Initial data model (issues #12, #18, #22, #34, #41, #42).

Revision ID: 0001
Revises:
Create Date: 2026-12-29
"""

from __future__ import annotations

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "0001"
down_revision: str | None = None
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

SLUG_PATTERN = r"^[a-z0-9]+(-[a-z0-9]+)*(/[a-z0-9]+(-[a-z0-9]+)*)?$"
ROOM_VALUES = "('fachada','sala-desarrollo','sala-ingles','belabs','zonas-comunes')"
EVENT_SOURCES = "('web','experience','server')"
REGISTRATION_SOURCES = "('web','experience')"


def _now() -> sa.TextClause:
    return sa.func.now()


def upgrade() -> None:
    op.create_table(
        "campaign_sources",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("utm_source", sa.String(length=100), nullable=True),
        sa.Column("utm_medium", sa.String(length=100), nullable=True),
        sa.Column("utm_campaign", sa.String(length=100), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.PrimaryKeyConstraint("id", name="pk_campaign_sources"),
        sa.UniqueConstraint(
            "utm_source",
            "utm_medium",
            "utm_campaign",
            name="uq_campaign_sources_utm",
            postgresql_nulls_not_distinct=True,
        ),
    )

    op.create_table(
        "experience_sessions",
        sa.Column("session_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("visitor_uuid", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("campaign_source_id", sa.BigInteger(), nullable=True),
        sa.Column("source", sa.String(length=16), nullable=False),
        sa.Column("app_version", sa.String(length=32), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("last_seen_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("last_seq", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.Column("last_occurred_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("end_reason", sa.String(length=16), nullable=True),
        sa.Column("active_seconds", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.CheckConstraint(
            "end_reason IS NULL OR end_reason IN "
            "('user_exit','navigated','page_closed','error','timeout')",
            name="ck_experience_sessions_end_reason_values",
        ),
        sa.CheckConstraint(
            "active_seconds >= 0",
            name="ck_experience_sessions_active_seconds_non_negative",
        ),
        sa.CheckConstraint("last_seq >= 0", name="ck_experience_sessions_last_seq_non_negative"),
        sa.CheckConstraint(
            f"source IN {EVENT_SOURCES}",
            name="ck_experience_sessions_source_values",
        ),
        sa.ForeignKeyConstraint(
            ["campaign_source_id"],
            ["campaign_sources.id"],
            name="fk_experience_sessions_campaign_source_id",
        ),
        sa.PrimaryKeyConstraint("session_id", name="pk_experience_sessions"),
    )
    op.create_index("ix_experience_sessions_visitor_uuid", "experience_sessions", ["visitor_uuid"])

    op.create_table(
        "analytics_events",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("event_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("type", sa.String(length=64), nullable=False),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("received_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.Column("visitor_uuid", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("session_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("source", sa.String(length=16), nullable=False),
        sa.Column("app_version", sa.String(length=32), nullable=False),
        sa.Column("contract_version", sa.SmallInteger(), server_default=sa.text("1"), nullable=False),
        sa.Column("synthetic", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("country", sa.String(length=2), nullable=True),
        sa.Column("department", sa.String(length=120), nullable=True),
        sa.Column("city", sa.String(length=120), nullable=True),
        sa.Column(
            "properties",
            postgresql.JSONB(astext_type=sa.Text()),
            server_default=sa.text("'{}'::jsonb"),
            nullable=False,
        ),
        sa.CheckConstraint(f"source IN {EVENT_SOURCES}", name="ck_analytics_events_source_values"),
        sa.ForeignKeyConstraint(
            ["session_id"],
            ["experience_sessions.session_id"],
            name="fk_analytics_events_session_id",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_analytics_events"),
        sa.UniqueConstraint("event_id", name="uq_analytics_events_event_id"),
    )
    op.create_index(
        "ix_analytics_events_type_occurred_at", "analytics_events", ["type", "occurred_at"]
    )
    op.create_index("ix_analytics_events_session_id", "analytics_events", ["session_id"])
    op.create_index("ix_analytics_events_visitor_uuid", "analytics_events", ["visitor_uuid"])

    op.create_table(
        "interested_coders",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("first_name", sa.String(length=100), nullable=False),
        sa.Column("last_name", sa.String(length=100), nullable=False),
        sa.Column("email", sa.String(length=254), nullable=False),
        sa.Column("document_type", sa.String(length=20), nullable=False),
        sa.Column("document_number", sa.String(length=32), nullable=False),
        sa.Column("phone", sa.String(length=20), nullable=False),
        sa.Column("birth_date", sa.Date(), nullable=False),
        sa.Column("campus_interest", sa.String(length=64), nullable=False),
        sa.Column("source", sa.String(length=16), nullable=False),
        sa.Column("source_ref", sa.String(length=128), nullable=True),
        sa.Column("visitor_uuid", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("dedupe_key", sa.String(length=128), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.CheckConstraint(
            f"source IN {REGISTRATION_SOURCES}",
            name="ck_interested_coders_source_values",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_interested_coders"),
        sa.UniqueConstraint("dedupe_key", name="uq_interested_coders_dedupe_key"),
    )
    op.create_index("ix_interested_coders_visitor_uuid", "interested_coders", ["visitor_uuid"])

    op.create_table(
        "consents",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("interested_coder_id", sa.BigInteger(), nullable=False),
        sa.Column("terms_version", sa.String(length=32), nullable=False),
        sa.Column("accepted_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("source", sa.String(length=16), nullable=False),
        sa.CheckConstraint(f"source IN {REGISTRATION_SOURCES}", name="ck_consents_source_values"),
        sa.ForeignKeyConstraint(
            ["interested_coder_id"],
            ["interested_coders.id"],
            name="fk_consents_interested_coder_id",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_consents"),
    )
    op.create_index("ix_consents_interested_coder_id", "consents", ["interested_coder_id"])

    op.create_table(
        "admin_users",
        sa.Column(
            "id",
            postgresql.UUID(as_uuid=True),
            server_default=sa.text("gen_random_uuid()"),
            nullable=False,
        ),
        sa.Column("username", sa.String(length=64), nullable=False),
        sa.Column("password_hash", sa.String(length=255), nullable=False),
        sa.Column("role", sa.String(length=16), nullable=False),
        sa.Column("failed_login_count", sa.Integer(), server_default=sa.text("0"), nullable=False),
        sa.Column("locked_until", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.CheckConstraint("role IN ('admin','analyst')", name="ck_admin_users_role_values"),
        sa.CheckConstraint(
            "failed_login_count >= 0",
            name="ck_admin_users_failed_login_count_non_negative",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_admin_users"),
        sa.UniqueConstraint("username", name="uq_admin_users_username"),
    )

    op.create_table(
        "admin_sessions",
        sa.Column(
            "id",
            postgresql.UUID(as_uuid=True),
            server_default=sa.text("gen_random_uuid()"),
            nullable=False,
        ),
        sa.Column("admin_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("token_hash", sa.String(length=64), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("revoked_at", sa.DateTime(timezone=True), nullable=True),
        sa.ForeignKeyConstraint(
            ["admin_user_id"],
            ["admin_users.id"],
            name="fk_admin_sessions_admin_user_id",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_admin_sessions"),
        sa.UniqueConstraint("token_hash", name="uq_admin_sessions_token_hash"),
    )
    op.create_index("ix_admin_sessions_admin_user_id", "admin_sessions", ["admin_user_id"])

    op.create_table(
        "audit_log",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("occurred_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.Column("admin_user_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("action", sa.String(length=64), nullable=False),
        sa.Column("target_type", sa.String(length=64), nullable=True),
        sa.Column("target_id", sa.String(length=128), nullable=True),
        sa.Column(
            "details",
            postgresql.JSONB(astext_type=sa.Text()),
            server_default=sa.text("'{}'::jsonb"),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["admin_user_id"],
            ["admin_users.id"],
            name="fk_audit_log_admin_user_id",
            ondelete="SET NULL",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_audit_log"),
    )
    op.create_index("ix_audit_log_occurred_at", "audit_log", ["occurred_at"])

    op.create_table(
        "privacy_requests",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("request_type", sa.String(length=16), nullable=False),
        sa.Column("status", sa.String(length=16), server_default="received", nullable=False),
        sa.Column("requester_hash", sa.String(length=64), nullable=False),
        sa.Column("interested_coder_id", sa.BigInteger(), nullable=True),
        sa.Column("visitor_uuid", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.Column("resolved_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("resolved_by", postgresql.UUID(as_uuid=True), nullable=True),
        sa.CheckConstraint(
            "request_type IN ('access','correction','deletion')",
            name="ck_privacy_requests_request_type_values",
        ),
        sa.CheckConstraint(
            "status IN ('received','in_progress','completed','rejected')",
            name="ck_privacy_requests_status_values",
        ),
        sa.ForeignKeyConstraint(
            ["interested_coder_id"],
            ["interested_coders.id"],
            name="fk_privacy_requests_interested_coder_id",
            ondelete="SET NULL",
        ),
        sa.ForeignKeyConstraint(
            ["resolved_by"],
            ["admin_users.id"],
            name="fk_privacy_requests_resolved_by",
            ondelete="SET NULL",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_privacy_requests"),
    )

    op.create_table(
        "daily_aggregates",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("day", sa.Date(), nullable=False),
        sa.Column("metric", sa.String(length=64), nullable=False),
        sa.Column("dimension", sa.String(length=128), server_default="", nullable=False),
        sa.Column("value", sa.BigInteger(), server_default=sa.text("0"), nullable=False),
        sa.CheckConstraint("value >= 0", name="ck_daily_aggregates_value_non_negative"),
        sa.PrimaryKeyConstraint("id", name="pk_daily_aggregates"),
        sa.UniqueConstraint(
            "day",
            "metric",
            "dimension",
            name="uq_daily_aggregates_day_metric_dimension",
        ),
    )

    op.create_table(
        "computers",
        sa.Column("id", sa.String(length=64), nullable=False),
        sa.Column("device_id", sa.String(length=64), nullable=False),
        sa.Column("room", sa.String(length=64), nullable=False),
        sa.Column("label", sa.String(length=120), nullable=False),
        sa.Column("power_on", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.CheckConstraint(f"id ~ '{SLUG_PATTERN}'", name="ck_computers_id_slug_format"),
        sa.CheckConstraint(f"room IN {ROOM_VALUES}", name="ck_computers_room_values"),
        sa.PrimaryKeyConstraint("id", name="pk_computers"),
        sa.UniqueConstraint("device_id", name="uq_computers_device_id"),
    )

    op.create_table(
        "media_assets",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("kind", sa.String(length=16), nullable=False),
        sa.Column("storage_name", sa.String(length=512), nullable=False),
        sa.Column("content_type", sa.String(length=64), nullable=False),
        sa.Column("size_bytes", sa.BigInteger(), nullable=False),
        sa.Column("width", sa.Integer(), nullable=True),
        sa.Column("height", sa.Integer(), nullable=True),
        sa.Column("duration_seconds", sa.Numeric(precision=10, scale=3), nullable=True),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("uploaded_by", sa.String(length=64), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.CheckConstraint("kind IN ('image','video')", name="ck_media_assets_kind_values"),
        sa.CheckConstraint("size_bytes >= 0", name="ck_media_assets_size_bytes_non_negative"),
        sa.PrimaryKeyConstraint("id", name="pk_media_assets"),
        sa.UniqueConstraint("sha256", name="uq_media_assets_sha256"),
        sa.UniqueConstraint("storage_name", name="uq_media_assets_storage_name"),
    )

    op.create_table(
        "screens",
        sa.Column("id", sa.String(length=64), nullable=False),
        sa.Column("screen_key", sa.String(length=64), nullable=False),
        sa.Column("kind", sa.String(length=16), nullable=False),
        sa.Column("room", sa.String(length=64), nullable=False),
        sa.Column("label", sa.String(length=120), nullable=False),
        sa.Column("computer_id", sa.String(length=64), nullable=True),
        sa.Column("power_on", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("fit", sa.String(length=16), server_default="cover", nullable=False),
        sa.Column("media_id", sa.BigInteger(), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.CheckConstraint(f"id ~ '{SLUG_PATTERN}'", name="ck_screens_id_slug_format"),
        sa.CheckConstraint("kind IN ('monitor','tv')", name="ck_screens_kind_values"),
        sa.CheckConstraint(f"room IN {ROOM_VALUES}", name="ck_screens_room_values"),
        sa.CheckConstraint("fit IN ('cover','contain')", name="ck_screens_fit_values"),
        sa.CheckConstraint(
            "kind <> 'monitor' OR computer_id IS NOT NULL",
            name="ck_screens_monitor_has_computer",
        ),
        sa.ForeignKeyConstraint(["computer_id"], ["computers.id"], name="fk_screens_computer_id"),
        sa.ForeignKeyConstraint(["media_id"], ["media_assets.id"], name="fk_screens_media_id"),
        sa.PrimaryKeyConstraint("id", name="pk_screens"),
        sa.UniqueConstraint("screen_key", name="uq_screens_screen_key"),
    )

    op.create_table(
        "screen_content",
        sa.Column("screen_id", sa.String(length=64), nullable=False),
        sa.Column("media_asset_id", sa.BigInteger(), nullable=False),
        sa.Column("fit", sa.String(length=16), server_default="cover", nullable=False),
        sa.Column("loop", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.Column("updated_by", sa.String(length=64), nullable=True),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.CheckConstraint("fit IN ('cover','contain')", name="ck_screen_content_fit_values"),
        sa.ForeignKeyConstraint(
            ["media_asset_id"],
            ["media_assets.id"],
            name="fk_screen_content_media_asset_id",
        ),
        sa.ForeignKeyConstraint(
            ["screen_id"],
            ["screens.id"],
            name="fk_screen_content_screen_id",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("screen_id", name="pk_screen_content"),
    )

    op.create_table(
        "catalog_revision",
        sa.Column("id", sa.SmallInteger(), autoincrement=False, nullable=False),
        sa.Column("revision", sa.BigInteger(), server_default=sa.text("0"), nullable=False),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=_now(), nullable=False),
        sa.CheckConstraint("id = 1", name="ck_catalog_revision_singleton"),
        sa.PrimaryKeyConstraint("id", name="pk_catalog_revision"),
    )


def downgrade() -> None:
    op.drop_table("catalog_revision")
    op.drop_table("screen_content")
    op.drop_table("screens")
    op.drop_table("media_assets")
    op.drop_table("computers")
    op.drop_table("daily_aggregates")
    op.drop_table("privacy_requests")
    op.drop_index("ix_audit_log_occurred_at", table_name="audit_log")
    op.drop_table("audit_log")
    op.drop_index("ix_admin_sessions_admin_user_id", table_name="admin_sessions")
    op.drop_table("admin_sessions")
    op.drop_table("admin_users")
    op.drop_index("ix_consents_interested_coder_id", table_name="consents")
    op.drop_table("consents")
    op.drop_index("ix_interested_coders_visitor_uuid", table_name="interested_coders")
    op.drop_table("interested_coders")
    op.drop_index("ix_analytics_events_visitor_uuid", table_name="analytics_events")
    op.drop_index("ix_analytics_events_session_id", table_name="analytics_events")
    op.drop_index("ix_analytics_events_type_occurred_at", table_name="analytics_events")
    op.drop_table("analytics_events")
    op.drop_index("ix_experience_sessions_visitor_uuid", table_name="experience_sessions")
    op.drop_table("experience_sessions")
    op.drop_table("campaign_sources")
