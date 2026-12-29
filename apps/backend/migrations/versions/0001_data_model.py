"""Initial data model: experience, analytics, registrations, screens (issue #12).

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


def upgrade() -> None:
    op.create_table(
        "campaign_sources",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("utm_source", sa.String(length=100), nullable=True),
        sa.Column("utm_medium", sa.String(length=100), nullable=True),
        sa.Column("utm_campaign", sa.String(length=100), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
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
        sa.Column("app_version", sa.String(length=32), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("last_seen_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("ended_reason", sa.String(length=16), nullable=True),
        sa.Column(
            "active_seconds",
            sa.Integer(),
            server_default=sa.text("0"),
            nullable=False,
        ),
        sa.CheckConstraint(
            "ended_reason IS NULL OR ended_reason IN "
            "('user_exit','navigated','page_closed','error','timeout')",
            name="ck_experience_sessions_ended_reason_values",
        ),
        sa.CheckConstraint(
            "active_seconds >= 0",
            name="ck_experience_sessions_active_seconds_non_negative",
        ),
        sa.ForeignKeyConstraint(
            ["campaign_source_id"],
            ["campaign_sources.id"],
            name="fk_experience_sessions_campaign_source_id",
        ),
        sa.PrimaryKeyConstraint("session_id", name="pk_experience_sessions"),
    )
    op.create_index(
        "ix_experience_sessions_visitor_uuid",
        "experience_sessions",
        ["visitor_uuid"],
    )

    op.create_table(
        "analytics_events",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("event_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("type", sa.String(length=64), nullable=False),
        sa.Column("occurred_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column(
            "received_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.Column("visitor_uuid", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("session_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("source", sa.String(length=16), nullable=False),
        sa.Column("app_version", sa.String(length=32), nullable=False),
        sa.Column(
            "contract_version",
            sa.SmallInteger(),
            server_default=sa.text("1"),
            nullable=False,
        ),
        sa.Column(
            "synthetic",
            sa.Boolean(),
            server_default=sa.text("false"),
            nullable=False,
        ),
        sa.Column(
            "properties",
            postgresql.JSONB(astext_type=sa.Text()),
            server_default=sa.text("'{}'::jsonb"),
            nullable=False,
        ),
        sa.CheckConstraint(
            f"source IN {EVENT_SOURCES}",
            name="ck_analytics_events_source_values",
        ),
        sa.ForeignKeyConstraint(
            ["session_id"],
            ["experience_sessions.session_id"],
            name="fk_analytics_events_session_id",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_analytics_events"),
        sa.UniqueConstraint("event_id", name="uq_analytics_events_event_id"),
    )
    op.create_index(
        "ix_analytics_events_type_occurred_at",
        "analytics_events",
        ["type", "occurred_at"],
    )
    op.create_index(
        "ix_analytics_events_session_id",
        "analytics_events",
        ["session_id"],
    )
    op.create_index(
        "ix_analytics_events_visitor_uuid",
        "analytics_events",
        ["visitor_uuid"],
    )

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
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.CheckConstraint(
            f"source IN {REGISTRATION_SOURCES}",
            name="ck_interested_coders_source_values",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_interested_coders"),
        sa.UniqueConstraint("dedupe_key", name="uq_interested_coders_dedupe_key"),
    )
    op.create_index(
        "ix_interested_coders_visitor_uuid",
        "interested_coders",
        ["visitor_uuid"],
    )

    op.create_table(
        "consents",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("interested_coder_id", sa.BigInteger(), nullable=False),
        sa.Column("terms_version", sa.String(length=32), nullable=False),
        sa.Column("accepted_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("source", sa.String(length=16), nullable=False),
        sa.CheckConstraint(
            f"source IN {REGISTRATION_SOURCES}",
            name="ck_consents_source_values",
        ),
        sa.ForeignKeyConstraint(
            ["interested_coder_id"],
            ["interested_coders.id"],
            name="fk_consents_interested_coder_id",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_consents"),
    )
    op.create_index(
        "ix_consents_interested_coder_id",
        "consents",
        ["interested_coder_id"],
    )

    op.create_table(
        "computers",
        sa.Column("id", sa.String(length=64), nullable=False),
        sa.Column("room", sa.String(length=64), nullable=False),
        sa.Column("label", sa.String(length=120), nullable=False),
        sa.Column(
            "power",
            sa.String(length=3),
            server_default="off",
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.CheckConstraint(
            f"id ~ '{SLUG_PATTERN}'",
            name="ck_computers_id_slug_format",
        ),
        sa.CheckConstraint(
            f"room IN {ROOM_VALUES}",
            name="ck_computers_room_values",
        ),
        sa.CheckConstraint(
            "power IN ('on','off')",
            name="ck_computers_power_values",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_computers"),
    )

    op.create_table(
        "screens",
        sa.Column("id", sa.String(length=64), nullable=False),
        sa.Column("kind", sa.String(length=16), nullable=False),
        sa.Column("room", sa.String(length=64), nullable=False),
        sa.Column("label", sa.String(length=120), nullable=False),
        sa.Column("computer_id", sa.String(length=64), nullable=True),
        sa.Column(
            "power",
            sa.String(length=3),
            server_default="off",
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.CheckConstraint(
            f"id ~ '{SLUG_PATTERN}'",
            name="ck_screens_id_slug_format",
        ),
        sa.CheckConstraint(
            "kind IN ('monitor','tv')",
            name="ck_screens_kind_values",
        ),
        sa.CheckConstraint(
            f"room IN {ROOM_VALUES}",
            name="ck_screens_room_values",
        ),
        sa.CheckConstraint(
            "power IN ('on','off')",
            name="ck_screens_power_values",
        ),
        sa.CheckConstraint(
            "kind <> 'monitor' OR computer_id IS NOT NULL",
            name="ck_screens_monitor_has_computer",
        ),
        sa.ForeignKeyConstraint(
            ["computer_id"],
            ["computers.id"],
            name="fk_screens_computer_id",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_screens"),
    )

    op.create_table(
        "media_assets",
        sa.Column("id", sa.BigInteger(), autoincrement=True, nullable=False),
        sa.Column("kind", sa.String(length=16), nullable=False),
        sa.Column("storage_key", sa.String(length=512), nullable=False),
        sa.Column("mime_type", sa.String(length=64), nullable=False),
        sa.Column("bytes", sa.BigInteger(), nullable=False),
        sa.Column("width", sa.Integer(), nullable=True),
        sa.Column("height", sa.Integer(), nullable=True),
        sa.Column("duration_seconds", sa.Numeric(precision=10, scale=3), nullable=True),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("uploaded_by", sa.String(length=64), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.CheckConstraint(
            "kind IN ('image','video')",
            name="ck_media_assets_kind_values",
        ),
        sa.CheckConstraint(
            "bytes >= 0",
            name="ck_media_assets_bytes_non_negative",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_media_assets"),
        sa.UniqueConstraint("sha256", name="uq_media_assets_sha256"),
        sa.UniqueConstraint("storage_key", name="uq_media_assets_storage_key"),
    )

    op.create_table(
        "screen_content",
        sa.Column("screen_id", sa.String(length=64), nullable=False),
        sa.Column("media_asset_id", sa.BigInteger(), nullable=False),
        sa.Column("fit", sa.String(length=16), server_default="cover", nullable=False),
        sa.Column("loop", sa.Boolean(), server_default=sa.text("true"), nullable=False),
        sa.Column("updated_by", sa.String(length=64), nullable=True),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.CheckConstraint(
            "fit IN ('cover','contain')",
            name="ck_screen_content_fit_values",
        ),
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
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.CheckConstraint("id = 1", name="ck_catalog_revision_singleton"),
        sa.PrimaryKeyConstraint("id", name="pk_catalog_revision"),
    )


def downgrade() -> None:
    op.drop_table("catalog_revision")
    op.drop_table("screen_content")
    op.drop_table("media_assets")
    op.drop_table("screens")
    op.drop_table("computers")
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
